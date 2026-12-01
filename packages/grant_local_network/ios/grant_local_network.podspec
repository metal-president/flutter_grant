#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_local_network.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_local_network'
  s.version          = '0.3.1'
  s.summary          = 'Local network permission for Flutter apps.'
  s.description      = <<-DESC
Local network permission for Flutter apps.
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_local_network/Sources/grant_local_network/**/*.swift'
  s.resource_bundles = { 'grant_local_network_privacy' => ['grant_local_network/Sources/grant_local_network/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
