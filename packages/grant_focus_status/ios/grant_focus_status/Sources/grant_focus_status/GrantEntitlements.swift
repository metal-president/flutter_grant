import Foundation
import MachO

/// Reads the app's own entitlements, so a bridge can tell a missing Xcode
/// capability before the framework ends the app for it, or never answers.
///
/// Device builds carry the entitlements in the code signature; simulator
/// builds in the `__TEXT,__entitlements` section. Both are read from the
/// running executable in memory, with public dyld APIs.
enum GrantEntitlements {
  /// False only when the entitlements were read and `key` is not true in
  /// them. When they cannot be read, the bridge calls the framework as is.
  static func allows(_ key: String) -> Bool {
    guard let values = cached else { return true }
    return values[key] as? Bool == true
  }

  /// The entitlements, read once; nil if they cannot be read.
  private static let cached: [String: Any]? = read()

  private static func read() -> [String: Any]? {
    guard let (header, slide) = executable() else { return nil }
    var size: UInt = 0
    if let bytes = getsectiondata(header, "__TEXT", "__entitlements", &size), size > 0 {
      return plist(Data(bytes: bytes, count: Int(size)))
    }
    return fromCodeSignature(header, slide: slide)
  }

  private static func executable() -> (UnsafePointer<mach_header_64>, Int)? {
    for i in 0..<_dyld_image_count() {
      guard let header = _dyld_get_image_header(i), header.pointee.filetype == UInt32(MH_EXECUTE),
        header.pointee.magic == MH_MAGIC_64
      else { continue }
      let header64 = UnsafeRawPointer(header).assumingMemoryBound(to: mach_header_64.self)
      return (header64, _dyld_get_image_vmaddr_slide(i))
    }
    return nil
  }

  private static func fromCodeSignature(_ header: UnsafePointer<mach_header_64>, slide: Int)
    -> [String: Any]?
  {
    var linkedit: segment_command_64?
    var signature: linkedit_data_command?
    var command = UnsafeRawPointer(header).advanced(by: MemoryLayout<mach_header_64>.size)
    for _ in 0..<header.pointee.ncmds {
      let load = command.load(as: load_command.self)
      if load.cmd == UInt32(LC_SEGMENT_64) {
        let segment = command.load(as: segment_command_64.self)
        if name(segment.segname) == "__LINKEDIT" { linkedit = segment }
      } else if load.cmd == UInt32(LC_CODE_SIGNATURE) {
        signature = command.load(as: linkedit_data_command.self)
      }
      command = command.advanced(by: Int(load.cmdsize))
    }
    guard let linkedit, let signature, signature.dataoff >= linkedit.fileoff,
      UInt64(signature.dataoff) + UInt64(signature.datasize) <= linkedit.fileoff + linkedit.filesize
    else { return nil }
    let address = slide + Int(linkedit.vmaddr) + Int(UInt64(signature.dataoff) - linkedit.fileoff)
    guard let base = UnsafeRawPointer(bitPattern: address) else { return nil }
    let length = Int(signature.datasize)
    // A SuperBlob (big-endian): magic, length, count, then (type, offset)
    // entries; the XML entitlements blob has magic 0xfade7171.
    guard length >= 12, big(base, 0) == 0xfade_0cc0 else { return nil }
    let count = Int(big(base, 8))
    guard 12 + count * 8 <= length else { return nil }
    for i in 0..<count {
      let offset = Int(big(base, 12 + i * 8 + 4))
      guard offset + 8 <= length, big(base, offset) == 0xfade_7171 else { continue }
      let blobLength = Int(big(base, offset + 4))
      guard blobLength >= 8, offset + blobLength <= length else { return nil }
      return plist(Data(bytes: base.advanced(by: offset + 8), count: blobLength - 8))
    }
    // Signed without entitlements.
    return [:]
  }

  private static func big(_ base: UnsafeRawPointer, _ offset: Int) -> UInt32 {
    UInt32(bigEndian: base.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
  }

  private static func name(
    _ tuple: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar,
              CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
  ) -> String {
    withUnsafeBytes(of: tuple) { raw in
      String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
    }
  }

  private static func plist(_ data: Data) -> [String: Any]? {
    try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
  }
}
