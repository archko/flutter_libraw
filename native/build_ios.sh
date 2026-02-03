#!/bin/bash
set -e

# 路径配置
SOURCE_DIR=$(pwd)/LibRaw-0.22.0
CMAKE_DIR=$(pwd)/LibRaw-cmake
OUTPUT_DIR=$(pwd)/../prebuilt/ios
mkdir -p $OUTPUT_DIR

# 定义需要编译的iOS架构
ARCHS=("arm64" "x86_64")

# 创建通用库目录
UNIVERSAL_DIR=${OUTPUT_DIR}/universal
mkdir -p $UNIVERSAL_DIR

for ARCH in "${ARCHS[@]}"; do
    echo "=== Building iOS for $ARCH ==="
    BUILD_DIR=${SOURCE_DIR}/build_ios_${ARCH}
    mkdir -p $BUILD_DIR
    cd $BUILD_DIR

    # 设置SDK路径
    if [ "$ARCH" == "arm64" ]; then
        SDK="iphoneos"
        PLATFORM="iPhoneOS"
    else
        SDK="iphonesimulator"
        PLATFORM="iPhoneSimulator"
    fi
    SDK_PATH=$(xcrun --show-sdk-path --sdk $SDK)

    cmake $SOURCE_DIR -C $CMAKE_DIR/LibRawConfig.cmake \
      -G "Unix Makefiles" \
      -DCMAKE_SYSTEM_NAME=iOS \
      -DCMAKE_OSX_SYSROOT=$SDK_PATH \
      -DCMAKE_OSX_ARCHITECTURES=$ARCH \
      -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0 \
      -DIOS_PLATFORM=$PLATFORM \
      -DENABLE_OPENMP=OFF \
      -DBUILD_SHARED_LIBS=OFF \
      -DBUILD_EXAMPLES=OFF

    make -j4

    # 复制编译好的.a文件
    mkdir -p ${OUTPUT_DIR}/${ARCH}
    cp ${BUILD_DIR}/lib/libraw.a ${OUTPUT_DIR}/${ARCH}/
done

# 创建通用库
lipo -create \
    ${OUTPUT_DIR}/arm64/libraw.a \
    ${OUTPUT_DIR}/x86_64/libraw.a \
    -output ${UNIVERSAL_DIR}/libraw.a

echo "LibRaw for iOS built successfully!"
