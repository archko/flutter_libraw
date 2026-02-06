#!/bin/bash
set -e

# 路径配置
LIBRAW_SOURCE_DIR=$(pwd)/LibRaw-0.22.0
CMAKE_SOURCE_DIR=$(pwd)/LibRaw-cmake
OUTPUT_DIR=$(pwd)/../prebuilt/android
mkdir -p $OUTPUT_DIR

# 定义需要编译的Android架构
ABIS=("arm64-v8a" "armeabi-v7a")

for ABI in "${ABIS[@]}"; do
    echo "=== Building Android for $ABI ==="
    BUILD_DIR=${CMAKE_SOURCE_DIR}/build_android_${ABI}
    mkdir -p $BUILD_DIR
    cd $BUILD_DIR

    cmake $CMAKE_SOURCE_DIR \
      -DCMAKE_SYSTEM_NAME=Android \
      -DCMAKE_ANDROID_NDK=$ANDROID_NDK_HOME \
      -DCMAKE_ANDROID_ARCH_ABI=$ABI \
      -DCMAKE_ANDROID_API_LEVEL=21 \
      -DENABLE_OPENMP=OFF \
      -DBUILD_SHARED_LIBS=ON \
      -DBUILD_EXAMPLES=OFF \
      -DLIBRAW_PATH=$LIBRAW_SOURCE_DIR \
      -DCMAKE_CXX_FLAGS="-D_FILE_OFFSET_BITS=64 -D__USE_FILE_OFFSET64 -D__ANDROID_API__=21 -D_LIBCPP_DISABLE_AVAILABILITY" \
      -DCMAKE_C_FLAGS="-D_FILE_OFFSET_BITS=64 -D__USE_FILE_OFFSET64 -D__ANDROID_API__=21" \
      -DCMAKE_TOOLCHAIN_FILE=$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake

    make -j4

    # 复制编译好的.so文件（修正路径）
    mkdir -p ${OUTPUT_DIR}/${ABI}
    cp ${BUILD_DIR}/libraw.so ${OUTPUT_DIR}/${ABI}/
done

echo "LibRaw for Android built successfully!"