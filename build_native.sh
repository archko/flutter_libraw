#!/bin/bash

echo "Building native libraw libraries for iOS and Android..."

# Check if CMake is installed
if ! command -v cmake &> /dev/null; then
    echo "CMake is not installed. Please install CMake first."
    exit 1
fi

# Build for iOS
echo "Building for iOS..."
mkdir -p ios/build
cd ios/build
cmake -G Xcode \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 \
  ..
cmake --build . --config Release
cd ../..

# Build for Android
echo "Building for Android..."
mkdir -p android/build
cd android/build
# Check if ANDROID_NDK is set
if [ -z "$ANDROID_NDK" ]; then
    echo "ANDROID_NDK environment variable is not set."
    echo "Please set it to your Android NDK path:"
    echo "export ANDROID_NDK=/path/to/android-ndk"
    exit 1
fi
cmake -G "Unix Makefiles" \
  -DCMAKE_TOOLCHAIN_FILE=$ANDROID_NDK/build/cmake/android.toolchain.cmake \
  -DANDROID_ABI=arm64-v8a \
  -DANDROID_PLATFORM=android-21 \
  ..
cmake --build . --config Release
cd ../..

echo "Native library build completed!"
