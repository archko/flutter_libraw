# Windows Support for flutter_libraw

This directory contains the Windows-specific implementation for the flutter_libraw plugin.

## Build Requirements

- Visual Studio 2019 or later with C++ support
- CMake 3.15 or later
- Windows 10 SDK

## Build Instructions

### Using CMake (Recommended)

1. Create build directory:
```bash
cd windows
mkdir build
cd build
```

2. Configure with CMake:
```bash
cmake .. -G "Visual Studio 16 2019" -A x64
```

3. Build the plugin:
```bash
cmake --build . --config Release
```

### Using Visual Studio

1. Open `flutter_libraw_plugin.sln` in Visual Studio
2. Select Debug or Release configuration
3. Build the solution

## Dependencies

The Windows implementation requires:
- `libraw.dll` - The LibRaw library (located in `../bin/libraw.dll`)
- Flutter Windows SDK headers
- Windows SDK

## File Structure

- `CMakeLists.txt` - CMake build configuration
- `flutter_libraw_plugin.cpp` - Main plugin implementation
- `flutter_libraw_plugin.h` - Plugin header file
- `flutter_libraw_plugin.vcxproj` - Visual Studio project file
- `flutter_libraw_plugin.vcxproj.filters` - Visual Studio filter configuration

## Integration

The Windows plugin is automatically detected by Flutter when building for the Windows platform. No additional configuration is required in your Flutter application.