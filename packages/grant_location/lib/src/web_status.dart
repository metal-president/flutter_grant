import 'package:grant/grant.dart';

/// The status after the browser was asked for the position. [errorCode] is
/// null when the position came, otherwise the code of the
/// `GeolocationPositionError`. [readStatus] reads the Permissions API, or
/// returns null when the browser cannot tell.
///
/// Closing the browser's prompt also ends in `PERMISSION_DENIED` (1),
/// although the browser can ask again, so the Permissions API decides where
/// it can. The other errors come after the user allowed it.
Future<PermissionStatus> statusAfterAsking(
  int? errorCode,
  Future<PermissionStatus?> Function() readStatus,
) async {
  if (errorCode != 1) return PermissionStatus.granted;
  return await readStatus() ?? PermissionStatus.denied;
}
