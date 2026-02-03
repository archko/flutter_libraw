cmake_minimum_required(VERSION 3.10)

# Set project name
project(libraw-android)

# Add the source directory containing headers
include_directories(${CMAKE_SOURCE_DIR}/../src)

# Create a static library target
add_library(libraw STATIC
    # We'll need the actual source files, but since only headers are provided,
    # we'll create a minimal implementation or use the headers to generate bindings
    # For now, create an empty library that includes the headers
)

# Set Android-specific properties
set_target_properties(libraw PROPERTIES
    ANDROID_STL c++_static
    ANDROID_CPP_FEATURES exceptions rtti
)

# Set architecture-specific compilation flags
if(ANDROID_ABI STREQUAL "arm64-v8a")
    set_target_properties(libraw PROPERTIES
        COMPILE_FLAGS "-DANDROID_ARM64=1"
    )
elseif(ANDROID_ABI STREQUAL "armeabi-v7a")
    set_target_properties(libraw PROPERTIES
        COMPILE_FLAGS "-DANDROID_ARM=1"
    )
elseif(ANDROID_ABI STREQUAL "x86_64")
    set_target_properties(libraw PROPERTIES
        COMPILE_FLAGS "-DANDROID_X86_64=1"
    )
endif()

# Install the library
install(TARGETS libraw
    ARCHIVE DESTINATION lib
    LIBRARY DESTINATION lib
    RUNTIME DESTINATION bin
)

# Install headers
install(DIRECTORY ${CMAKE_SOURCE_DIR}/../src/
    DESTINATION include/libraw
    FILES_MATCHING PATTERN "*.h"
)
