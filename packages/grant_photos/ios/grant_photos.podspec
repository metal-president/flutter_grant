#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint grant_photos.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'grant_photos'
  s.version          = '0.4.1'
  s.summary          = 'Photos and videos permission for Flutter apps.'
  s.description      = <<-DESC
Photos and videos permission for Flutter apps.
                       DESC
  s.homepage         = 'https://github.com/metal-president/flutter_grant'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Teruaki Kinoshita' => 'https://github.com/metal-president' }
  s.source           = { :path => '.' }
  s.source_files = 'grant_photos/Sources/grant_photos/**/*.swift'
  s.resource_bundles = { 'grant_photos_privacy' => ['grant_photos/Sources/grant_photos/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'
  # Not linked on its own: see the target in grant_photos/Package.swift.
  s.frameworks = 'PhotosUI'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.9'
end
