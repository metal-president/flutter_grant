import Foundation
import HealthKit

/// HealthKit permission for a set of data types, called from Dart through
/// FFIgen bindings. The app needs the HealthKit capability: the bridge
/// first reads the app's entitlements and reports -4 when the HealthKit one
/// is missing. If they cannot be read, the error HealthKit reports tells.
///
/// Types are HealthKit identifiers separated by commas, such as
/// "HKQuantityTypeIdentifierStepCount". iOS does not tell whether the user
/// allowed reading, only whether the app has asked; writing is reported per
/// type.
///
/// Status codes: 0 not determined (the app has not asked for every type),
/// 1 granted (asked; every write type allowed), 2 denied (a write type was
/// declined), 6 unsupported (no health data on this device); -1 when
/// Info.plist lacks NSHealthShareUsageDescription (reading) or
/// NSHealthUpdateUsageDescription (writing); -2 when HealthKit failed;
/// -3 when an identifier is unknown or a write type cannot be written;
/// -4 when the app lacks the HealthKit capability.
@objc(GrantHealthBridge)
public final class GrantHealthBridge: NSObject {
  private static let store = HKHealthStore()

  @objc public static func isAvailable() -> Bool { HKHealthStore.isHealthDataAvailable() }

  /// False only when the entitlements were read and lack HealthKit.
  private static let hasCapability = GrantEntitlements.allows("com.apple.developer.healthkit")

  @objc public static func status(_ read: String, write: String, done: @convention(c) (Int) -> Void)
  {
    guard HKHealthStore.isHealthDataAvailable() else { return done(6) }
    guard hasCapability else { return done(-4) }
    guard let readTypes = objectTypes(read), let writeTypes = sampleTypes(write) else {
      return done(-3)
    }
    store.getRequestStatusForAuthorization(toShare: writeTypes, read: readTypes) { status, error in
      if let error { return done(failure(error)) }
      switch status {
      case .unnecessary:
        let declined = writeTypes.contains { store.authorizationStatus(for: $0) == .sharingDenied }
        done(declined ? 2 : 1)
      default:
        done(0)
      }
    }
  }

  @objc public static func request(_ read: String, write: String, done: @convention(c) (Int) -> Void)
  {
    guard HKHealthStore.isHealthDataAvailable() else { return done(6) }
    let info = Bundle.main
    if !read.isEmpty, info.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") == nil {
      return done(-1)
    }
    if !write.isEmpty, info.object(forInfoDictionaryKey: "NSHealthUpdateUsageDescription") == nil {
      return done(-1)
    }
    guard hasCapability else { return done(-4) }
    guard let readTypes = objectTypes(read), let writeTypes = sampleTypes(write) else {
      return done(-3)
    }
    store.requestAuthorization(toShare: writeTypes, read: readTypes) { _, error in
      if let error { return done(failure(error)) }
      status(read, write: write, done: done)
    }
  }

  /// -4 for the error HealthKit reports without the entitlement (when the
  /// entitlements could not be read beforehand), else -2.
  private static func failure(_ error: Error) -> Int {
    "\(error)".contains("entitlement") ? -4 : -2
  }

  private static func objectTypes(_ list: String) -> Set<HKObjectType>? {
    var types = Set<HKObjectType>()
    for id in ids(list) {
      guard let type = objectType(id) else { return nil }
      types.insert(type)
    }
    return types
  }

  private static func sampleTypes(_ list: String) -> Set<HKSampleType>? {
    var types = Set<HKSampleType>()
    for id in ids(list) {
      guard let type = objectType(id) as? HKSampleType else { return nil }
      types.insert(type)
    }
    return types
  }

  private static func ids(_ list: String) -> [String] {
    list.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter {
      !$0.isEmpty
    }
  }

  private static func objectType(_ id: String) -> HKObjectType? {
    if let type = HKObjectType.quantityType(forIdentifier: HKQuantityTypeIdentifier(rawValue: id)) {
      return type
    }
    if let type = HKObjectType.categoryType(forIdentifier: HKCategoryTypeIdentifier(rawValue: id)) {
      return type
    }
    if let type = HKObjectType.characteristicType(
      forIdentifier: HKCharacteristicTypeIdentifier(rawValue: id))
    {
      return type
    }
    if let type = HKObjectType.correlationType(
      forIdentifier: HKCorrelationTypeIdentifier(rawValue: id))
    {
      return type
    }
    let others: [HKObjectType] = [
      HKObjectType.workoutType(),
      HKObjectType.activitySummaryType(),
      HKObjectType.audiogramSampleType(),
      HKObjectType.electrocardiogramType(),
      HKSeriesType.workoutRoute(),
      HKSeriesType.heartbeat(),
    ]
    return others.first { $0.identifier == id }
  }
}
