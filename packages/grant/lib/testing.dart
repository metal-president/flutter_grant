/// Fakes for app tests: reproduce any permission state without the OS.
///
/// ```dart
/// setUp(() {
///   GrantTesting.install(FakeGrant()
///     ..setStatus(grant.camera, PermissionStatus.notDetermined)
///     ..onRequest(grant.camera,
///         const RequestResult(PermissionStatus.denied,
///             dialog: PromptDialog.notShown)));
/// });
/// tearDown(GrantTesting.reset);
/// ```
library;

export 'src/testing/fake_grant.dart';
