import 'package:flutter_test/flutter_test.dart';
import 'package:grant/grant_native.dart';
import 'package:grant/testing.dart';
import 'package:grant_photos/grant_photos.dart';
import 'package:grant_photos/src/backend_native.dart';

const _images = 'android.permission.READ_MEDIA_IMAGES';
const _video = 'android.permission.READ_MEDIA_VIDEO';
const _selected = 'android.permission.READ_MEDIA_VISUAL_USER_SELECTED';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AndroidPermissions.platform = const JniAndroidPlatform());

  test('Android 14 asks again to show the picker while limited', () async {
    final android =
        FakeAndroidPlatform(
            version: (sdk: 34, targetSdk: 34),
            declared: {_images, _video, _selected},
          )
          ..state[_selected] = AndroidPermissionState.granted
          ..state[_images] = AndroidPermissionState.denied
          ..state[_video] = AndroidPermissionState.denied
          ..grantOnRequest = {_selected};
    AndroidPermissions.platform = android;
    final result = await androidPhotosPermissionBackend().requestMore(
      grant.photos,
      null,
    );
    expect(result.status, PermissionStatus.limited);
    expect(android.requests.single, [_images, _video, _selected]);
  });

  test('without limited access nothing is shown', () async {
    final android = FakeAndroidPlatform(
      version: (sdk: 34, targetSdk: 34),
      declared: {_images, _video, _selected},
    );
    AndroidPermissions.platform = android;
    final result = await androidPhotosPermissionBackend().requestMore(
      grant.photos,
      null,
    );
    expect(result.dialog, PromptDialog.notShown);
    expect(android.requests, isEmpty);
  });

  test('presentLimitedPicker through the fake', () async {
    final fake = FakeGrant()
      ..onRequestMore(
        grant.photos,
        const RequestResult(
          PermissionStatus.limited,
          dialog: PromptDialog.shown,
        ),
      );
    GrantTesting.install(fake);
    addTearDown(GrantTesting.reset);
    expect(
      (await grant.photos.presentLimitedPicker()).dialog,
      PromptDialog.shown,
    );
  });
}
