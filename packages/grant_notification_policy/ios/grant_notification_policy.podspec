#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_notification_policy.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_notification_policy'
  s.version          = '0.1.0'
  s.summary          = 'Notification policy (Do Not Disturb) access permission for Flutter apps (Android only; iOS reports it as unsupported).'
  s.description      = <<-DESC
Notification policy (Do Not Disturb) access permission for Flutter apps (Android only; iOS reports it as unsupported).
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_notification_policy/Sources/grant_notification_policy/**/*.swift'
  s.resource_bundles = { 'grant_notification_policy_privacy' => ['grant_notification_policy/Sources/grant_notification_policy/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
