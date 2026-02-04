import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_libraw/flutter_libraw.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'dart:async';
import 'package:flutter/foundation.dart'; // 引入 compute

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

// 定义解码结果类
class DecodeResult {
  final Uint8List? imageBytes;
  final String cameraInfo;
  final String? errorMessage;
  final String format;

  DecodeResult({this.imageBytes, this.cameraInfo = '', this.errorMessage, this.format = ''});
}

// 定义 Isolate 需要的参数包
class DecodeParams {
  final String filePath;
  // 这里假设 flutterLibRawBindings 等是全局可见的，或者需要传入地址
  DecodeParams(this.filePath);
}

class DngDecoder extends StatefulWidget {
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
        allowedExtensions: ['dng', 'cr2', 'nef', 'arw', 'jpg', 'png'],
      );

      if (result != null && result.files.single.path != null) {
        String path = result.files.single.path!;
        setState(() {
          _displayImageBytes = null;
          _cameraInfo = '';
          _isProcessing = true;
          _processingStatus = '正在处理...';
        });

        // 异步执行解码
        _startAsyncDecode(path);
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

      // 提取信息
      final make = arrayToString64(ptr.ref.idata.make);
      final model = arrayToString64(ptr.ref.idata.model);
      final info = '$make $model';

      // 解码处理
      flutterLibRawBindings.libraw_unpack(ptr);
      flutterLibRawBindings.libraw_dcraw_process(ptr);

      final errorCodePtr = calloc<Int>();
      final memImagePtr = flutterLibRawBindings.libraw_dcraw_make_mem_image(ptr, errorCodePtr);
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

        // 转换为 Image 对象进行 JPEG 压缩 (耗时操作)
        final image = img.Image(width: processed.width, height: processed.height);
        
        // 简化填充逻辑
        for (int i = 0; i < processed.width * processed.height; i++) {
          final r = rawData[i * 3];
          final g = rawData[i * 3 + 1];
          final b = rawData[i * 3 + 2];
          image.setPixelRgb(i % processed.width, i ~/ processed.width, r, g, b);
        }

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

  Future<String> _detectFileFormat(File file) async {
    final raf = await file.open();
    final header = await raf.read(8);
    await raf.close();
    
    final hex = header.map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
    if (hex.startsWith('FFD8')) return 'JPEG';
    if (hex.startsWith('89504E47')) return 'PNG';
    if (hex.startsWith('49492A00') || hex.startsWith('4D4D002A')) return 'RAW/TIFF';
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
                decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
                child: Image.memory(
                  _displayImageBytes!,
                  fit: BoxFit.contain,
                  // 增加加载占位
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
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