import 'dart:async';

import 'package:flutter/services.dart';

class RawSystemDecoder {
  static const MethodChannel _channel = MethodChannel('flutter_libraw');

  static Future<Uint8List?> decodeRaw(String path) async {
    try {
      // 告诉原生端：我们要全尺寸解码并转成高质量 JPEG 传回
      final Uint8List? result =
          await _channel.invokeMethod('decodeRawToJpg', {'path': path});
      return result;
    } catch (e) {
      print("系统解码失败: $e");
      return null;
    }
  }
}
