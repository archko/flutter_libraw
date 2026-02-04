#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint libraw.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'flutter_libraw'
  s.version          = '0.0.1'
  s.summary          = 'A flutter plugin to show raw images'
  s.description      = <<-DESC
A flutter plugin to show native file picker dialogs
                       DESC
  s.homepage         = 'flutter_libraw'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'Miguel Ruivo, Dominik Roszkowski'
  s.source           = { :path => '.' }
  s.source_files = 'Sources/**/*.swift'

  s.resource_bundles = {'libraw_privacy' => ['Sources/libraw/PrivacyInfo.xcprivacy']}

  s.dependency 'FlutterMacOS'

  s.platform = :osx, '10.13'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end
