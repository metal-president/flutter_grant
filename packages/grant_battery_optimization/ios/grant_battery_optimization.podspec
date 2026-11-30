#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_battery_optimization.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_battery_optimization'
  s.version          = '0.2.0'
  s.summary          = 'Battery optimization exemption permission for Flutter apps (Android only; iOS reports it as unsupported).'
  s.description      = <<-DESC
Battery optimization exemption permission for Flutter apps (Android only; iOS reports it as unsupported).
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_battery_optimization/Sources/grant_battery_optimization/**/*.swift'
  s.resource_bundles = { 'grant_battery_optimization_privacy' => ['grant_battery_optimization/Sources/grant_battery_optimization/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
