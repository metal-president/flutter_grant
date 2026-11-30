/// `Dart_PostCObject` (`NativeApi.postCObject` in Dart): posts a message to a
/// Dart port from any thread, and returns 0 without posting when the port is
/// closed, for example after a hot restart.
public typealias DartPost = @convention(c) (Int64, UnsafeMutableRawPointer?) -> Int8

/// A `Dart_CObject` of type `Dart_CObject_kNull` (0), the message the
/// watchers post. Zeroed, large enough for the struct, and never freed.
let dartNull: UnsafeMutableRawPointer = {
  let pointer = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16)
  pointer.initializeMemory(as: UInt8.self, repeating: 0, count: 64)
  return pointer
}()
