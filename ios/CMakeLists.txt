cmake_minimum_required(VERSION 3.10)

# Set project name
project(libraw-ios)

# Add the source directory containing headers
include_directories(${CMAKE_SOURCE_DIR}/../src)

# Create a static library target
add_library(libraw STATIC
    # We'll need the actual source files, but since only headers are provided,
    # we'll create a minimal implementation or use the headers to generate bindings
    # For now, create an empty library that includes the headers
)

# Set iOS-specific properties
set_target_properties(libraw PROPERTIES
    XCODE_ATTRIBUTE_ENABLE_BITCODE "NO"
    XCODE_ATTRIBUTE_VALID_ARCHS "arm64 x86_64"
    XCODE_ATTRIBUTE_DEVELOPMENT_TEAM "YOUR_TEAM_ID"
)

# Set architecture-specific compilation flags
if(IOS_ARCH STREQUAL "arm64")
    set_target_properties(libraw PROPERTIES
        COMPILE_FLAGS "-DIOS_ARM64=1"
    )
elseif(IOS_ARCH STREQUAL "x86_64")
    set_target_properties(libraw PROPERTIES
        COMPILE_FLAGS "-DIOS_X86_64=1"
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
