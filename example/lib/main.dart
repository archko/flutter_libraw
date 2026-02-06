import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'; // 引入 compute
import 'package:flutter/material.dart';
import 'package:flutter_libraw/flutter_libraw.dart';
import 'package:flutter_libraw/raw_system_decoder.dart';
import 'package:image/image.dart' as img;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter LibRaw DNG Decoder',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: DngDecoder(),
    );
  }
}

class DecodeResult {
  final Uint8List? imageBytes;
  final String cameraInfo;
  final String? errorMessage;
  final String format;

  DecodeResult({
    this.imageBytes,
    this.cameraInfo = '',
    this.errorMessage,
    this.format = '',
  });
}

class DecodeParams {
  final String filePath;

  DecodeParams(this.filePath);
}

class DngDecoder extends StatefulWidget {
  const DngDecoder({super.key});

  @override
  _DngDecoderState createState() => _DngDecoderState();
}

class _DngDecoderState extends State<DngDecoder> {
  bool _isLoaded = false;
  bool _isProcessing = false;
  String _cameraInfo = '';
  Uint8List? _displayImageBytes; // 直接存储内存数据
  String _processingStatus = '';

  @override
  void initState() {
    super.initState();
    //_loadLibRaw();
  }

  static Future<void> _loadLibRaw() async {
    try {
      bool loaded = await loadLibRawForPlatform();
      //setState(() => _isLoaded = loaded);
    } catch (e) {
      //setState(() => _isLoaded = false);
    }
  }

  Future<void> _pickDngFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          "cr2",
          "cr3",
          "nef",
          "nrw",
          "arw",
          "raf",
          "dng",
          "rw2",
          "crw",
          "jpg",
          "png",
          "raw",
          "orf",
          "sr2",
          "srf",
          "srw",
          "pef",
          "3fr",
          "rw2",
          "nrw",
          "crw"
        ],
      );

      if (result != null && result.files.single.path != null) {
        String path = result.files.single.path!;
        setState(() {
          _displayImageBytes = null;
          _cameraInfo = '';
          _isProcessing = true;
          _processingStatus = '正在处理...';
        });

        Uint8List? uint8List = await RawSystemDecoder.decodeRaw(path);
        if (uint8List != null) {
          setState(() {
            _displayImageBytes = uint8List;
            _processingStatus = '解码成功 (内存加载)';
            _isProcessing = false;
          });
        } else {
          print("异步执行软解码");
          _startAsyncDecode(path);
        }
      }
    } catch (e) {
      print('Error picking file: $e');
    }
  }

  // 1. 异步解码逻辑
  Future<void> _startAsyncDecode(String path) async {
    try {
      final file = File(path);
      final format = await _detectFileFormat(file);

      if (format != 'RAW/TIFF' && format != 'UNKNOWN') {
        // 如果是普通图片，直接从内存读取显示，不走 LibRaw
        final bytes = await file.readAsBytes();
        setState(() {
          _displayImageBytes = bytes;
          _cameraInfo = '$format 图像';
          _isProcessing = false;
          _processingStatus = '加载完成';
        });
        return;
      }

      // 如果是 RAW，启动后台 Isolate
      // compute 会在独立线程执行 _rawDecodeWorker
      final result = await compute(_rawDecodeWorker, path);

      setState(() {
        if (result.errorMessage != null) {
          _processingStatus = result.errorMessage!;
        } else {
          _displayImageBytes = result.imageBytes;
          _cameraInfo = result.cameraInfo;
          _processingStatus = '解码成功 (内存加载)';
        }
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _processingStatus = '程序异常: $e';
      });
    }
  }

  // 2. 顶级函数：在后台 Isolate 中运行
  static DecodeResult _rawDecodeWorker(String path) {
    _loadLibRaw();
    Pointer<libraw_data_t> ptr = flutterLibRawBindings.libraw_init(0);
    try {
      final pathPtr = path.toNativeUtf8();
      int openRes = flutterLibRawBindings.libraw_open_file(ptr, pathPtr.cast());
      calloc.free(pathPtr);

      if (openRes != 0) return DecodeResult(errorMessage: '无法打开RAW: $openRes');

      ptr.ref.params.half_size = 1; // 尺寸减半
      ptr.ref.params.user_qual = 0; // 最快算法 (Linear)
      ptr.ref.params.four_color_rgb = 1; // 减少内存复制
      // 提取信息
      final make = arrayToString64(ptr.ref.idata.make);
      final model = arrayToString64(ptr.ref.idata.model);
      final info = '$make $model';

      // 解码处理
      flutterLibRawBindings.libraw_unpack(ptr);
      flutterLibRawBindings.libraw_dcraw_process(ptr);

      final errorCodePtr = calloc<Int>();
      final memImagePtr =
          flutterLibRawBindings.libraw_dcraw_make_mem_image(ptr, errorCodePtr);
      final errorCode = errorCodePtr.value;
      calloc.free(errorCodePtr);

      if (memImagePtr == nullptr || errorCode != 0) {
        return DecodeResult(errorMessage: '内存解码失败');
      }

      try {
        final processed = memImagePtr.ref;
        // 计算偏移获取数据指针 (与你之前逻辑一致)
        final dataPtr = memImagePtr.cast<Uint8>().elementAt(16);
        final rawData = pointerToUint8List(dataPtr, processed.data_size);

        final image = img.Image.fromBytes(
          width: processed.width,
          height: processed.height,
          bytes: rawData.buffer,
          numChannels: 3,
          format: img.Format.uint8,
        );

        // 直接编码为内存中的字节流
        final jpegBytes = img.encodeJpg(image, quality: 90);

        return DecodeResult(
          imageBytes: Uint8List.fromList(jpegBytes),
          cameraInfo: info,
        );
      } finally {
        flutterLibRawBindings.libraw_dcraw_clear_mem(memImagePtr);
      }
    } catch (e) {
      return DecodeResult(errorMessage: 'Isolate 内部错误: $e');
    } finally {
      flutterLibRawBindings.libraw_close(ptr);
    }
  }

  static DecodeResult _rawDecodeThumbWorker(String path) {
    _loadLibRaw();
    Pointer<libraw_data_t> ptr = flutterLibRawBindings.libraw_init(0);
    try {
      final pathPtr = path.toNativeUtf8();
      int openRes = flutterLibRawBindings.libraw_open_file(ptr, pathPtr.cast());
      calloc.free(pathPtr);

      if (openRes != 0) return DecodeResult(errorMessage: '无法打开RAW: $openRes');

      // 1. 尝试解包缩略图
      int unpackRes = flutterLibRawBindings.libraw_unpack_thumb(ptr);
      if (unpackRes != 0) return DecodeResult(errorMessage: '解包缩略图失败');

      final errorCodePtr = calloc<Int>();
      final memThumbPtr =
          flutterLibRawBindings.libraw_dcraw_make_mem_thumb(ptr, errorCodePtr);
      final errorCode = errorCodePtr.value;
      calloc.free(errorCodePtr);

      if (memThumbPtr == nullptr || errorCode != 0) {
        return DecodeResult(errorMessage: '提取缩略图内存失败');
      }

      try {
        final processed = memThumbPtr.ref;
        // 这里的 16 是 libraw_processed_image_t 结构体在 32/64 位环境下的标准头部偏移
        // 如果报错，我们需要更安全地定位数据起始点
        final Uint8List fullData =
            memThumbPtr.cast<Uint8>().asTypedList(processed.data_size + 16);

        // 截取掉结构体头部的 16 字节，得到纯数据
        Uint8List rawData = fullData.sublist(16);

        print("processed:${processed.type}");
        // --- 核心修正逻辑：处理 JPEG 格式 ---
        if (processed.type == 4) {
          // LIBRAW_IMAGE_JPEG

          // 寻找 JPEG 的真正起点 0xFF 0xD8 (SOI Marker)
          // 有时候 LibRaw 提取的数据头部会包含几字节垃圾字符导致 Skia 报错
          int startOffset = 0;
          for (int i = 0; i < rawData.length - 1; i++) {
            if (rawData[i] == 0xFF && rawData[i + 1] == 0xD8) {
              startOffset = i;
              break;
            }
          }

          if (startOffset > 0 || rawData.length > processed.data_size) {
            // 重新裁剪数据，只保留合法的 JPEG 部分
            rawData = rawData.sublist(startOffset);
          }

          // 校验 JPEG 结束符 0xFF 0xD9 (可选，预防数据不完整)
          if (rawData.isEmpty)
            return DecodeResult(errorMessage: '无效的 JPEG 数据流');

          return DecodeResult(
            imageBytes: rawData, // 直接返回裁剪后的字节流
            cameraInfo:
                '${arrayToString64(ptr.ref.idata.make)} ${arrayToString64(ptr.ref.idata.model)}',
          );
        }

        // --- 处理 Bitmap 格式 ---
        else if (processed.type == 1) {
          // LIBRAW_IMAGE_BITMAP
          // processed.colors 应该是 3 (RGB)
          // 关键：使用 img.Image.fromBytes 极速构建
          final image = img.Image.fromBytes(
            width: processed.width,
            height: processed.height,
            bytes: rawData.buffer,
            // 使用 buffer 避免逐个像素拷贝
            numChannels: 3,
            format: img.Format.uint8,
            order: img.ChannelOrder.rgb, // 尼康通常是 RGB
          );

          // 将位图压缩为 JPEG 供 Flutter 显示
          // 在 A20 上质量设为 80 可以在清晰度和编码速度间取得平衡
          final jpegBytes = img.encodeJpg(image, quality: 80);

          return DecodeResult(
            imageBytes: Uint8List.fromList(jpegBytes),
            cameraInfo: '${arrayToString64(ptr.ref.idata.model)} (Rendered)',
          );
        }

        return DecodeResult(errorMessage: '不支持的缩略图类型: ${processed.type}');
      } finally {
        flutterLibRawBindings.libraw_dcraw_clear_mem(memThumbPtr);
      }
    } catch (e) {
      return DecodeResult(errorMessage: '解码异常: $e');
    } finally {
      flutterLibRawBindings.libraw_close(ptr);
    }
  }

  Future<String> _detectFileFormat(File file) async {
    final raf = await file.open();
    final header = await raf.read(8);
    await raf.close();

    final hex = header
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join('')
        .toUpperCase();
    if (hex.startsWith('FFD8')) return 'JPEG';
    if (hex.startsWith('89504E47')) return 'PNG';
    if (hex.startsWith('49492A00') || hex.startsWith('4D4D002A'))
      return 'RAW/TIFF';
    return 'UNKNOWN';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('异步内存解码器')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildStatusCard(),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isProcessing ? null : _pickDngFile,
              icon: const Icon(Icons.photo_library),
              label: Text(_isProcessing ? '处理中...' : '选择并解码'),
            ),
            const SizedBox(height: 20),
            if (_isProcessing) const CircularProgressIndicator(),
            Text(_processingStatus),
            const SizedBox(height: 20),
            // 3. 使用 Image.memory 直接显示
            if (_displayImageBytes != null)
              Container(
                height: 400,
                width: double.infinity,
                decoration:
                    BoxDecoration(border: Border.all(color: Colors.grey)),
                child: Image.memory(
                  _displayImageBytes!,
                  fit: BoxFit.contain,
                  // 增加加载占位
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded) return child;
                    return AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOut,
                      child: child,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: ListTile(
        leading: Icon(Icons.bolt, color: Colors.orange),
        title: Text('解码'),
        subtitle: Text(_cameraInfo.isEmpty ? '等待选择文件' : '相机信息: $_cameraInfo'),
      ),
    );
  }
}
