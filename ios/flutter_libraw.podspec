require 'json'

package = JSON.parse(File.read(File.join('..', 'pubspec.json')))

Pod::Spec.new do |s|
  s.name              = 'flutter_libraw'
  s.version           = package['version']
  s.summary           = package['description']
  s.description       = package['description']
  s.homepage          = package['repository']
  s.license           = package['license']
  s.authors           = package['author']
  s.source            = { :git => 'https://github.com/Limeslice-Software-Foundation/flutter-libraw.git' }
  s.source_files      = 'Classes/**/*'
  s.public_header_files = 'Classes/**/*.h'
  s.dependency 'Flutter'
  s.platform          = :ios, '12.0'

  # Flutter.framework does not contain a i386 slice. Only armv7 and arm64 in
  # iOS.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'VALID_ARCHS' => 'arm64 x86_64' }
  
  # Add libraw static library support
  s.vendored_libraries = '../bin/libraw.a', '../bin/libraw_r.a'
  s.preserve_paths = '../bin/libraw.a', '../bin/libraw_r.a'
  s.xcconfig = { 
    'HEADER_SEARCH_PATHS' => '"${PODS_ROOT}/../src"', 
    'LIBRARY_SEARCH_PATHS' => '"${PODS_ROOT}/../bin"' 
  }

  # Ensure bitcode is disabled for static libraries
  s.pod_target_xcconfig = { 
    'ENABLE_BITCODE' => 'NO',
    'DEFINES_MODULE' => 'YES',
    'VALID_ARCHS' => 'arm64 x86_64'
  }
end
