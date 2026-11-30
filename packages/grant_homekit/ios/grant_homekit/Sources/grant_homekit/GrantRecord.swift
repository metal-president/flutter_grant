import Foundation

/// Small values the bridge keeps between launches, such as whether it asked
/// already. They live in a file in Application Support that is excluded from
/// backups, which also keeps it out of a transfer to a new device: a value
/// carried to another device, where the permission itself is not restored,
/// would describe a question that was never asked there.
///
/// grant 0.2 kept them in UserDefaults. Those values are dropped, not moved:
/// one restored from a backup cannot be told from one written on this device,
/// and a stale value is worse than none (the next request finds the state
/// again).
enum GrantRecord {
  private static let lock = NSLock()
  /// The values read or set in this process, which also cover a file that
  /// could not be written.
  private static var values: [String: Int] = [:]
  /// The directory, once created and excluded from backups.
  private static var directory: URL?

  /// The value of `key`, or 0 if none was set.
  static func integer(_ key: String) -> Int {
    lock.lock()
    defer { lock.unlock() }
    if let value = values[key] { return value }
    UserDefaults.standard.removeObject(forKey: legacyKey(key))
    // No directory yet: 0, and read again next time.
    guard let file = file(key) else { return 0 }
    var value = 0
    if let data = try? Data(contentsOf: file) {
      value = Int(String(decoding: data, as: UTF8.self)) ?? 0
    } else if FileManager.default.fileExists(atPath: file.path) {
      return 0  // Exists but cannot be read now: read again next time.
    }
    values[key] = value
    return value
  }

  /// Sets `key` to `value`.
  static func set(_ value: Int, forKey key: String) {
    lock.lock()
    defer { lock.unlock() }
    values[key] = value
    UserDefaults.standard.removeObject(forKey: legacyKey(key))
    guard let file = file(key) else { return }
    do {
      // Not protected: the value says only whether the app asked, and apps
      // can be launched in the background before the first unlock.
      try Data(String(value).utf8).write(to: file, options: [.atomic, .noFileProtection])
    } catch {
      // Better no value than an outdated one on the next launch.
      try? FileManager.default.removeItem(at: file)
    }
  }

  /// The UserDefaults key of grant 0.2 for `key`, which used the prefix
  /// `com.ttechapp.` before the packages moved to `com.t_tech_app.`.
  private static func legacyKey(_ key: String) -> String {
    key.replacingOccurrences(of: "com.t_tech_app.", with: "com.ttechapp.")
  }

  /// The file of `key` in a directory excluded from backups, created if
  /// needed; nil if it cannot be created.
  private static func file(_ key: String) -> URL? {
    if let directory { return directory.appendingPathComponent(key) }
    guard
      var directory = FileManager.default.urls(
        for: .applicationSupportDirectory, in: .userDomainMask
      ).first?.appendingPathComponent("com.t_tech_app.grant", isDirectory: true)
    else { return nil }
    do {
      try FileManager.default.createDirectory(
        at: directory, withIntermediateDirectories: true,
        attributes: [.protectionKey: FileProtectionType.none])
      var values = URLResourceValues()
      values.isExcludedFromBackup = true
      try directory.setResourceValues(values)
    } catch {
      return nil
    }
    Self.directory = directory
    return directory.appendingPathComponent(key)
  }
}
