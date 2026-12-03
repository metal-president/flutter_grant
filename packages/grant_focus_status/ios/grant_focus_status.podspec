#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_focus_status.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_focus_status'
  s.version          = '0.4.0'
  s.summary          = 'Focus status permission for Flutter apps (iOS only; Android reports it as unsupported).'
  s.description      = <<-DESC
Focus status permission for Flutter apps (iOS only; Android reports it as unsupported).
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_focus_status/Sources/grant_focus_status/**/*.swift'
  s.resource_bundles = { 'grant_focus_status_privacy' => ['grant_focus_status/Sources/grant_focus_status/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
