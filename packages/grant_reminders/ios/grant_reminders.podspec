#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_reminders.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_reminders'
  s.version          = '0.3.3'
  s.summary          = 'Reminders permission for Flutter apps (iOS only; Android reports it as unsupported).'
  s.description      = <<-DESC
Reminders permission for Flutter apps (iOS only; Android reports it as unsupported).
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_reminders/Sources/grant_reminders/**/*.swift'
  s.resource_bundles = { 'grant_reminders_privacy' => ['grant_reminders/Sources/grant_reminders/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
