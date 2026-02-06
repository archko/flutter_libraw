cmake_minimum_required(VERSION 3.15)
project(flutter_libraw_plugin)

# Add libraw library
add_library(libraw SHARED IMPORTED)
set_target_properties(libraw PROPERTIES
    IMPORTED_LOCATION "${CMAKE_CURRENT_SOURCE_DIR}/../bin/libraw.dll"
    IMPORTED_LOCATION_DEBUG "${CMAKE_CURRENT_SOURCE_DIR}/../bin/libraw.dll"
)

# Include directories
include_directories(
    "${CMAKE_CURRENT_SOURCE_DIR}/../src"
    "${CMAKE_CURRENT_SOURCE_DIR}/include"
)

# Source files
set(SOURCES
    flutter_libraw_plugin.cpp
    flutter_libraw_plugin.h
)

# Create plugin library
add_library(${PROJECT_NAME} SHARED ${SOURCES})

# Link libraries
target_link_libraries(${PROJECT_NAME} PRIVATE libraw)

# Set C++ standard
target_compile_features(${PROJECT_NAME} PRIVATE cxx_std_17)