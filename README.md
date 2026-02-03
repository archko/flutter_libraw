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

You can use the provided build script to compile native libraries for iOS and Android:

```bash
# Make sure you have CMake installed
# For iOS, make sure you have Xcode command line tools installed
# For Android, make sure you have Android NDK installed and ANDROID_NDK environment variable set

./build_native.sh
```

See [BUILD_REQUIREMENTS.md](BUILD_REQUIREMENTS.md) for detailed build requirements and setup instructions.

### iOS Build Instructions

To compile libraw for iOS, use the provided CMakeLists.txt:

```bash
# Create build directory
mkdir -p ios/build
cd ios/build

# Configure for iOS (arm64)
cmake -G Xcode \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 \
  ..

# Build
cmake --build . --config Release
```

### Android Build Instructions

To compile libraw for Android, use the provided CMakeLists.txt:

```bash
# Create build directory
mkdir -p android/build
cd android/build

# Configure for Android (arm64-v8a)
# Make sure ANDROID_NDK environment variable is set
# e.g., export ANDROID_NDK=/path/to/android-ndk

cmake -G "Unix Makefiles" \
  -DCMAKE_TOOLCHAIN_FILE=$ANDROID_NDK/build/cmake/android.toolchain.cmake \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=android-21 \
  ..

# Build
cmake --build . --config Release
```

## Building Flutter App

To build for iOS:
```bash
cd example
flutter build ios --no-codesign
```

To build for Android:
```bash
cd example
flutter build apk
```

## License

MIT License
