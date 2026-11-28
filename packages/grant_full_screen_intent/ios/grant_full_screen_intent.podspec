#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_full_screen_intent.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_full_screen_intent'
  s.version          = '0.0.1'
  s.summary          = 'Full-screen intent notification permission for Flutter apps (Android only; iOS reports it as unsupported).'
  s.description      = <<-DESC
Full-screen intent notification permission for Flutter apps (Android only; iOS reports it as unsupported).
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_full_screen_intent/Sources/grant_full_screen_intent/**/*.swift'
  s.resource_bundles = { 'grant_full_screen_intent_privacy' => ['grant_full_screen_intent/Sources/grant_full_screen_intent/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
