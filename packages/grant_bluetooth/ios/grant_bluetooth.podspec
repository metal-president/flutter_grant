#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_bluetooth.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_bluetooth'
  s.version          = '0.1.0'
  s.summary          = 'Bluetooth permission for Flutter apps.'
  s.description      = <<-DESC
Bluetooth permission for Flutter apps.
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_bluetooth/Sources/grant_bluetooth/**/*.swift'
  s.resource_bundles = { 'grant_bluetooth_privacy' => ['grant_bluetooth/Sources/grant_bluetooth/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
