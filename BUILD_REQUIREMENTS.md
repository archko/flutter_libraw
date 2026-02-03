# Build Requirements

## Prerequisites

### iOS Build Requirements
- Xcode (12.0 or later)
- Xcode Command Line Tools
- CMake (3.10 or later)

### Android Build Requirements
- Android Studio with Android NDK installed
- ANDROID_NDK environment variable set to your NDK installation path
- CMake (3.10 or later)

## Environment Setup

### iOS Setup
```bash
# Install Xcode command line tools
xcode-select --install

# Verify Xcode is installed
xcode-select -p
```

### Android Setup
```bash
# Set ANDROID_NDK environment variable
export ANDROID_NDK=/path/to/android-ndk

# Add to your shell profile (~/.zshrc or ~/.bash_profile)
echo 'export ANDROID_NDK=/path/to/android-ndk' >> ~/.zshrc
source ~/.zshrc
```

## Build Process

1. Run `./build_native.sh` to compile native libraries for iOS and Android
2. Run `./build.sh` to build the Flutter app for both platforms
3. The compiled native libraries will be placed in the appropriate directories for each platform
