import Foundation
import HomeKit

/// HomeKit permission, called from Dart through FFIgen bindings. The app
/// needs the HomeKit capability: the bridge first reads the app's
/// entitlements and reports -4 when the HomeKit one is missing. If they
/// cannot be read, it calls HomeKit as is.
///
/// iOS reads the status only through a home manager, and creating the first
/// one shows the dialog. So until the app has asked, the status is "not
/// determined" without creating one.
///
/// Status codes: 0 not determined, 1 granted, 2 denied, 3 restricted;
/// -1 when Info.plist has no NSHomeKitUsageDescription; -4 when the app
/// lacks the HomeKit capability.
@objc(GrantHomeKitBridge)
public final class GrantHomeKitBridge: NSObject {
  @objc public static func status(_ done: @convention(c) (Int) -> Void) {
    HomeKitRequest.status(done)
  }
  @objc public static func request(_ done: @convention(c) (Int) -> Void) {
    HomeKitRequest.request(done)
  }
}

/// The delegate side of `GrantHomeKitBridge`: one instance per pending call.
final class HomeKitRequest: NSObject, HMHomeManagerDelegate {
  private static let requestedKey = "com.t_tech_app.grant.homekit.requested"
  private static var active: [HomeKitRequest] = []
  private var manager: HMHomeManager?
  private var done: (@convention(c) (Int) -> Void)?

  /// False only when the entitlements were read and lack HomeKit.
  private static let hasCapability = GrantEntitlements.allows("com.apple.developer.homekit")

  static func status(_ done: @convention(c) (Int) -> Void) {
    guard hasCapability else { return done(-4) }
    guard GrantRecord.integer(requestedKey) == 1 else { return done(0) }
    start(done)
  }

  static func request(_ done: @convention(c) (Int) -> Void) {
    guard Bundle.main.object(forInfoDictionaryKey: "NSHomeKitUsageDescription") != nil else {
      done(-1)
      return
    }
    guard hasCapability else { return done(-4) }
    GrantRecord.set(1, forKey: requestedKey)
    start(done)
  }

  private static func start(_ done: @escaping @convention(c) (Int) -> Void) {
    DispatchQueue.main.async {
      let bridge = HomeKitRequest()
      bridge.done = done
      active.append(bridge)
      let manager = HMHomeManager()
      bridge.manager = manager
      manager.delegate = bridge
      if manager.authorizationStatus.contains(.determined) { bridge.finish() }
    }
  }

  public func homeManager(
    _ manager: HMHomeManager, didUpdate status: HMHomeManagerAuthorizationStatus
  ) {
    if status.contains(.determined) { finish() }
  }

  private func finish() {
    guard let done, let manager else { return }
    self.done = nil
    let status = manager.authorizationStatus
    manager.delegate = nil
    self.manager = nil
    if status.contains(.authorized) {
      done(1)
    } else if status.contains(.restricted) {
      done(3)
    } else if status.contains(.determined) {
      done(2)
    } else {
      done(0)
    }
    Self.active.removeAll { $0 === self }
  }
}
