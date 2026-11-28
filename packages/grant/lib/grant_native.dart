/// For the grant permission packages: iOS and Android helpers. Import it
/// only where `dart:ffi` is available (`if (dart.library.ffi)`). Apps do not
/// need this library.
library;

export 'src/native/android.dart';
export 'src/native/fake_android.dart';
export 'src/native/ios.dart';
