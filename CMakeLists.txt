cmake_minimum_required(VERSION 3.10)
project(libraw)

# Set C++ standard
set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Add the source directory containing headers
include_directories(src)

# Create a static library target
add_library(libraw STATIC
    # We'll need the actual source files, but since only headers are provided,
    # we'll create a minimal implementation or use the headers to generate bindings
    # For now, create an empty library that includes the headers
)

# Set iOS-specific properties
if(APPLE AND IOS)
    set_target_properties(libraw PROPERTIES
        XCODE_ATTRIBUTE_ENABLE_BITCODE "NO"
        XCODE_ATTRIBUTE_VALID_ARCHS "arm64 x86_64"
        XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "YOUR_TEAM_ID"
    )
endif()

# Set Android-specific properties
if(ANDROID)
    set_target_properties(libraw PROPERTIES
        ANDROID_STL c++_static
        ANDROID_CPP_FEATURES exceptions rtti
    )
    
    # Set architecture-specific properties
    if(ANDROID_ABI STREQUAL "arm64-v8a")
        set_target_properties(libraw PROPERTIES
            COMPILE_FLAGS "-DANDROID_ARM64=1"
        )
    endif()
endif()

# Install the library
install(TARGETS libraw
    ARCHIVE DESTINATION lib
    LIBRARY DESTINATION lib
    RUNTIME DESTINATION bin
)

# Install headers
install(DIRECTORY src/
    DESTINATION include/libraw
    FILES_MATCHING PATTERN "*.h"
)
