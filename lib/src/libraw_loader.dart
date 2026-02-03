// Licensed to the Limeslice Software Foundation (LSF) under one or more
// contributor license agreements.  See the NOTICE file distributed with
// this work for additional information regarding copyright ownership.
// The LSF licenses this file to You under the MIT License (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
// https://limeslice.org/license.txt
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.
import 'dart:ffi';
import 'dart:io';
import 'package:flutter_libraw/flutter_libraw.dart';
import 'package:path_provider/path_provider.dart';

/// The name of the library file to load.
const String _libName = 'libraw';

/// A reference to the bindings.
late FlutterLibRawBindings flutterLibRawBindings;

/// Determine the library name based on the current platform.
String determineLibraryName() {
  if (Platform.isMacOS) {
    return '$_libName.dylib';
  }
  if (Platform.isIOS) {
    // iOS uses static libraries (.a files) or frameworks
    return '$_libName.a';
  }
  if (Platform.isAndroid || Platform.isLinux) {
    return '$_libName.so';
  }
  if (Platform.isWindows) {
    return '$_libName.dll';
  }
  throw UnsupportedError('Unknown platform: ${Platform.operatingSystem}');
}

/// Load the dynamic library from the given file. Returns true if successful,
/// false otherwise
Future<bool> loadLibRaw(File file) async {
  try {
    flutterLibRawBindings =
        FlutterLibRawBindings(DynamicLibrary.open(file.path));
    return true;
  } catch (err) {
    return false;
  }
}

/// Load libraw library for the current platform.
/// For iOS, copies the static library to the app's documents directory.
/// For Android, copies the shared library to the app's native library directory.
Future<bool> loadLibRawForPlatform() async {
  try {
    String libraryName = determineLibraryName();
    File libFile;
    
    if (Platform.isIOS) {
      // For iOS, copy the static library from assets to documents directory
      final documentsDir = await getApplicationDocumentsDirectory();
      libFile = File('${documentsDir.path}/$libraryName');
      
      // Check if library already exists
      if (!libFile.existsSync()) {
        // Copy from project's bin directory
        final binDir = Directory('../bin');
        final sourceFile = File('${binDir.path}/$libraryName');
        
        if (sourceFile.existsSync()) {
          await sourceFile.copy(libFile.path);
        } else {
          // Try alternative iOS library names
          final altNames = ['libraw.a', 'libraw_r.a'];
          bool copied = false;
          for (final altName in altNames) {
            final altFile = File('${binDir.path}/$altName');
            if (altFile.existsSync()) {
              await altFile.copy(libFile.path);
              copied = true;
              break;
            }
          }
          if (!copied) {
            return false;
          }
        }
      }
    } else if (Platform.isAndroid) {
      // For Android, copy the shared library from assets
      final appDir = await getApplicationSupportDirectory();
      libFile = File('${appDir.path}/$libraryName');
      
      // Check if library already exists
      if (!libFile.existsSync()) {
        // Copy from project's bin directory
        final binDir = Directory('../bin');
        final sourceFile = File('${binDir.path}/$libraryName');
        
        if (sourceFile.existsSync()) {
          await sourceFile.copy(libFile.path);
        } else {
          return false;
        }
      }
    } else {
      // For other platforms, use the standard approach
      final binDir = Directory('../bin');
      libFile = File('${binDir.path}/$libraryName');
    }

    return await loadLibRaw(libFile);
  } catch (e) {
    print('Error loading libraw for platform: $e');
    return false;
  }
}
