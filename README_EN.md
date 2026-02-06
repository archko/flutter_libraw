# flutter_libraw

A Flutter plugin forked from Flutter_libraw (whose source code has been removed). This is a Flutter plugin for reading camera RAW files.

Compared to Flutter_libraw, this version adds a system plugin for reading RAW files, which fully utilizes the existing decoding capabilities of iOS/macOS/Android systems. LibRaw decoding is relatively much slower.

## Supported Platforms

Currently supports iOS, macOS, Android, Windows, and Linux

### iOS Support
- Run `build_ios.sh` in the native directory to generate the corresponding iOS dependency libraries in the prebuilt/ directory, then copy them to your project.

### Android Support
- Run `build_android.sh` in the native directory, then copy the libraries from the prebuilt/ directory to your project.

## Building from Source

### Android
- cd native
- git clone github.com:LibRaw/LibRaw-cmake.git
- Download LibRaw-0.22.0, extract it to native as LibRaw-0.22.0

- cd native
- ./build_android.sh
- Copy prebuilt/android/arm64-v8a/libraw.so to example/android/app/src/main/jniLibs/arm64-v8a/libraw.so
- cd example & flutter run

### iOS
- Refer to Android compilation
- ./build_ios.sh

### macOS
- cd example
- flutter run -d macos
- If you encounter "dylib not found" errors, use: export DYLD_LIBRARY_PATH=flutter_libraw/bin:$DYLD_LIBRARY_PATH

### Windows
- cd example
- flutter run -d windows
- Windows doesn't provide a plugin and relies on libraw decoding

## Features

- **System Decoding**: Utilizes native platform capabilities for faster RAW file processing
- **LibRaw Fallback**: Falls back to LibRaw decoding when system decoding is not available
- **Cross-platform**: Supports all major platforms with consistent API
- **Performance Optimized**: Prioritizes system decoders for better performance

## Performance Comparison

- **System Decoders**: Fast, hardware-accelerated, platform-native
- **LibRaw**: Slower but provides consistent behavior across platforms

## License

MIT License