# flutter_libraw

Flutter_libraw is a Dart/Flutter package that provides bindings for the LibRaw C library to read camera RAW files.

## Platform Support

This package now supports both iOS and Android platforms:

### iOS Support
- Added iOS plugin structure with Swift implementation
- Created iOS Podfile and podspec for native library integration
- Added iOS-specific library loading logic
- Created example iOS project structure
- Added CMakeLists.txt for building libraw from source for iOS

### Android Support  
- Added Android plugin structure with Java implementation
- Created Android build configuration files
- Added Android-specific library loading logic
- Updated example app to support Android
- Added CMakeLists.txt for building libraw from source for Android

## Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_libraw: ^0.0.2
```

## Usage

See the example app for usage instructions.

## Native Libraries

The package includes header files in `src/` directory that can be used to compile libraw for iOS and Android platforms.

## Building Native Libraries from Source

cd native
git clone github.com:LibRaw/LibRaw-cmake.git

### android
download LibRaw-0.22.0, unzip to :
native/LibRaw-0.22.0

cd native
./build_android.sh 
copy prebuilt/android/arm64-v8a/libraw.so to example/android/app/src/main/jniLibs/arm64-v8a/libraw.so
cd example & flutter run

### ios
./native/build_ios.sh

###
mac:
export DYLD_LIBRARY_PATH=/Users/archko/nas/Projects/flutter_libraw/bin:$DYLD_LIBRARY_PATH
flutter run -d macos 

## License

MIT License
