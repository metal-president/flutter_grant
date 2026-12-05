#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_nearby_wifi.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_nearby_wifi'
  s.version          = '0.4.2'
  s.summary          = 'Nearby Wi-Fi devices permission for Flutter apps (Android only; iOS reports it as unsupported).'
  s.description      = <<-DESC
Nearby Wi-Fi devices permission for Flutter apps (Android only; iOS reports it as unsupported).
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_nearby_wifi/Sources/grant_nearby_wifi/**/*.swift'
  s.resource_bundles = { 'grant_nearby_wifi_privacy' => ['grant_nearby_wifi/Sources/grant_nearby_wifi/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
