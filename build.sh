#!/bin/bash

echo "Building flutter_libraw for iOS and Android..."

# Build native libraries first
echo "Building native libraries..."
./build_native.sh

# Build for iOS
echo "Building for iOS..."
cd example
flutter build ios --no-codesign
cd ..

# Build for Android
echo "Building for Android..."
cd example
flutter build apk
cd ..

echo "Build completed!"
