import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_libraw/flutter_libraw.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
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
      home: const DngDecoder(),
    );
  }
}

class DngDecoder extends StatefulWidget {
  const DngDecoder({super.key});

  @override
  State<DngDecoder> createState() => _DngDecoderState();
}

class _DngDecoderState extends State<DngDecoder> {
  bool _isLoaded = false;
  bool _isProcessing = false;
  String _cameraInfo = '';
  File? _selectedDngFile;
  File? _decodedImage;
  String _processingStatus = '';

  @override
  void initState() {
    super.initState();
    _loadLibRaw();
  }

  Future<void> _loadLibRaw() async {
    try {
      bool loaded = await loadLibRawForPlatform();
      setState(() {
        _isLoaded = loaded;
      });
      
      if (_isLoaded) {
        print('LibRaw loaded successfully');
      }
    } catch (e) {
      print('Error loading libraw: $e');
      setState(() {
        _isLoaded = false;
      });
    }
  }

  Future<void> _pickDngFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['dng', 'cr2', 'nef', 'arw'],
      );

      if (result != null) {
        setState(() {
          _selectedDngFile = File(result.files.single.path!);
          _decodedImage = null;
          _cameraInfo = '';
          _processingStatus = '';
        });
        _decodeDngFile();
      }
    } catch (e) {
      print('Error picking file: $e');
    }
  }

  Future<void> _decodeDngFile() async {
    if (!_isLoaded || _selectedDngFile == null) return;

    setState(() {
      _isProcessing = true;
      _processingStatus = '正在检测文件格式...';
    });

    try {
      print('=== Processing File ===');
      print('File path: ${_selectedDngFile!.path}');
      
      bool fileExists = await _selectedDngFile!.exists();
      if (!fileExists) {
        print('File does not exist!');
        setState(() {
          _isProcessing = false;
          _processingStatus = '文件不存在';
        });
        return;
      }

      // 检测文件实际格式
      final fileFormat = await _detectFileFormat(_selectedDngFile!);
      print('Detected file format: $fileFormat');
      
      if (fileFormat == 'JPEG' || fileFormat == 'PNG' || fileFormat == 'GIF' || fileFormat == 'BMP') {
        // 如果是标准图像格式，直接显示
        setState(() {
          _decodedImage = _selectedDngFile;
          _isProcessing = false;
          _processingStatus = '检测到$fileFormat格式，直接显示';
          _cameraInfo = '$fileFormat 图像';
        });
        return;
      }
      
      // 如果是RAW格式，使用LibRaw解码
      setState(() {
        _processingStatus = '正在打开RAW文件...';
      });

      // 初始化LibRaw
      Pointer<libraw_data_t> ptr = flutterLibRawBindings.libraw_init(0);
      print('LibRaw initialized: $ptr');

      // 打开RAW文件
      final pathPtr = _selectedDngFile!.absolute.path.toNativeUtf8();
      print('Opening RAW file: ${_selectedDngFile!.absolute.path}');
      
      int result = flutterLibRawBindings.libraw_open_file(ptr, pathPtr.cast());
      calloc.free(pathPtr);

      if (result != 0) {
        print('Failed to open RAW file, error code: $result');
        final errorMsgPtr = flutterLibRawBindings.libraw_strerror(result);
        if (errorMsgPtr != nullptr) {
          final errorMsg = errorMsgPtr.cast<Utf8>().toDartString();
          print('LibRaw error: $errorMsg');
        }
        flutterLibRawBindings.libraw_close(ptr);
        setState(() {
          _isProcessing = false;
          _processingStatus = '打开RAW文件失败: $result';
        });
        return;
      }

      setState(() {
        _processingStatus = '正在读取相机信息...';
      });

      // 获取相机信息
      final make = arrayToString64(ptr.ref.idata.make);
      final model = arrayToString64(ptr.ref.idata.model);
      final width = ptr.ref.sizes.width;
      final height = ptr.ref.sizes.height;
      
      print('Camera: $make $model');
      print('Image size: ${width}x${height}');
      
      setState(() {
        _cameraInfo = '$make $model (${width}x${height})';
        _processingStatus = '正在解压RAW数据...';
      });

      // 解压RAW数据
      int unpackResult = flutterLibRawBindings.libraw_unpack(ptr);
      print('libraw_unpack result: $unpackResult');
      
      if (unpackResult != 0) {
        print('Failed to unpack RAW data');
        flutterLibRawBindings.libraw_close(ptr);
        setState(() {
          _isProcessing = false;
          _processingStatus = '解压RAW数据失败';
        });
        return;
      }

      setState(() {
        _processingStatus = '正在处理图像...';
      });

      // 处理图像
      int processResult = flutterLibRawBindings.libraw_dcraw_process(ptr);
      print('libraw_dcraw_process result: $processResult');
      
      if (processResult != 0) {
        print('Failed to process image');
        flutterLibRawBindings.libraw_close(ptr);
        setState(() {
          _isProcessing = false;
          _processingStatus = '处理图像失败';
        });
        return;
      }

      setState(() {
        _processingStatus = '正在保存图像...';
      });

      // 保存为PPM文件
      Directory tempDir = await getTemporaryDirectory();
      File ppmFile = File('${tempDir.path}/decoded_${DateTime.now().millisecondsSinceEpoch}.ppm');
      
      final ppmPathPtr = ppmFile.absolute.path.toNativeUtf8();
      int writeResult = flutterLibRawBindings.libraw_dcraw_ppm_tiff_writer(ptr, ppmPathPtr.cast());
      calloc.free(ppmPathPtr);
      
      if (writeResult != 0) {
        print('Failed to write PPM file, error: $writeResult');
        flutterLibRawBindings.libraw_close(ptr);
        setState(() {
          _isProcessing = false;
          _processingStatus = '保存图像失败';
        });
        return;
      }

      // 清理
      flutterLibRawBindings.libraw_close(ptr);

      print('DNG decoded successfully, saved to: ${ppmFile.path}');
      
      // 验证文件是否创建成功
      bool fileCreated = await ppmFile.exists();
      if (!fileCreated) {
        print('ERROR: PPM file was not created!');
        setState(() {
          _isProcessing = false;
          _processingStatus = '文件创建失败';
        });
        return;
      }

      final fileSize = (await ppmFile.stat()).size;
      print('PPM file size: $fileSize bytes');
      
      if (fileSize < 100) {
        print('WARNING: PPM file is too small ($fileSize bytes)');
        setState(() {
          _isProcessing = false;
          _processingStatus = 'PPM文件太小';
        });
        return;
      }

      setState(() {
        _processingStatus = '正在转换图像格式...';
      });

      // 将PPM转换为JPEG格式
      try {
        final jpegFile = await _convertPpmToJpeg(ppmFile, width, height);
        
        // 删除临时的PPM文件
        try {
          await ppmFile.delete();
        } catch (e) {
          print('Warning: Failed to delete PPM file: $e');
        }

        setState(() {
          _decodedImage = jpegFile;
          _isProcessing = false;
          _processingStatus = '解码完成！';
        });
        
      } catch (e) {
        print('Error converting PPM to JPEG: $e');
        // 如果转换失败，尝试使用原始的PPM文件
        setState(() {
          _decodedImage = ppmFile;
          _isProcessing = false;
          _processingStatus = '解码完成（使用PPM格式）';
        });
      }

    } catch (e) {
      print('Error decoding DNG: $e');
      print('Error type: ${e.runtimeType}');
      setState(() {
        _isProcessing = false;
        _processingStatus = '解码出错: ${e.toString()}';
      });
    }
  }

  Future<String> _detectFileFormat(File file) async {
    try {
      final randomAccessFile = await file.open();
      final header = await randomAccessFile.read(8); // 读取前8字节
      await randomAccessFile.close();
      
      // 检查常见的图像文件魔数
      if (header.length >= 2) {
        final headerHex2 = header.sublist(0, 2).map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
        
        // JPEG: FF D8
        if (headerHex2 == 'FFD8') {
          return 'JPEG';
        }
        
        // PNG: 89 50 4E 47 0D 0A 1A 0A
        if (header.length >= 8) {
          final headerHex8 = header.sublist(0, 8).map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
          if (headerHex8 == '89504E470D0A1A0A') {
            return 'PNG';
          }
        }
        
        // GIF: 47 49 46 38 (GIF8)
        if (header.length >= 4) {
          final headerHex4 = header.sublist(0, 4).map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
          if (headerHex4 == '47494638') {
            return 'GIF';
          }
        }
        
        // BMP: 42 4D (BM)
        if (headerHex2 == '424D') {
          return 'BMP';
        }
        
        // TIFF/RAW: 49 49 2A 00 (little-endian) or 4D 4D 00 2A (big-endian)
        if (header.length >= 4) {
          final headerHex4 = header.sublist(0, 4).map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
          if (headerHex4 == '49492A00' || headerHex4 == '4D4D002A') {
            return 'RAW/TIFF';
          }
        }
      }
      
      return 'UNKNOWN';
    } catch (e) {
      print('Error detecting file format: $e');
      return 'ERROR';
    }
  }

  Future<File> _convertPpmToJpeg(File ppmFile, int width, int height) async {
    try {
      print('Converting PPM to JPEG...');
      
      // 读取PPM文件
      final ppmBytes = await ppmFile.readAsBytes();
      print('PPM bytes length: ${ppmBytes.length}');
      
      // 跳过PPM文件头
      int headerEnd = 0;
      int newlineCount = 0;
      for (int i = 0; i < ppmBytes.length; i++) {
        if (ppmBytes[i] == 0x0A) { // '\n'
          newlineCount++;
          if (newlineCount == 3) {
            headerEnd = i + 1;
            break;
          }
        }
      }
      
      if (headerEnd == 0) {
        throw Exception('Invalid PPM header');
      }
      
      print('PPM header ends at: $headerEnd');
      print('Expected image data size: ${width * height * 3} bytes');
      
      // 创建图像对象
      final image = img.Image(width: width, height: height);
      
      // 复制像素数据
      int dataIndex = headerEnd;
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          if (dataIndex + 2 >= ppmBytes.length) {
            break;
          }
          
          final r = ppmBytes[dataIndex];
          final g = ppmBytes[dataIndex + 1];
          final b = ppmBytes[dataIndex + 2];
          
          image.setPixelRgb(x, y, r, g, b);
          dataIndex += 3;
        }
      }
      
      // 编码为JPEG
      final jpegBytes = img.encodeJpg(image, quality: 85);
      print('JPEG encoded, size: ${jpegBytes.length} bytes');
      
      // 保存JPEG文件
      Directory tempDir = await getTemporaryDirectory();
      File jpegFile = File('${tempDir.path}/decoded_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await jpegFile.writeAsBytes(jpegBytes);
      
      print('JPEG saved to: ${jpegFile.path}');
      return jpegFile;
      
    } catch (e) {
      print('Error in PPM to JPEG conversion: $e');
      print('Error type: ${e.runtimeType}');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DNG Decoder'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 状态显示
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isLoaded ? Icons.check_circle : Icons.error,
                          color: _isLoaded ? Colors.green : Colors.red,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          _isLoaded ? 'LibRaw已加载' : 'LibRaw加载失败',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _isLoaded ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    ),
                    if (_cameraInfo.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('相机: $_cameraInfo'),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // 文件选择按钮
            ElevatedButton.icon(
              onPressed: _pickDngFile,
              icon: const Icon(Icons.folder_open),
              label: const Text('选择DNG文件'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // 处理状态
            if (_isProcessing || _processingStatus.isNotEmpty)
              Card(
                color: _isProcessing ? Colors.blue[50] : Colors.green[50],
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      if (_isProcessing)
                        const CircularProgressIndicator(),
                      const SizedBox(height: 10),
                      Text(
                        _processingStatus,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _isProcessing ? Colors.blue : Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            
            const SizedBox(height: 20),
            
            // 解码后的图像
            if (_decodedImage != null)
              Expanded(
                child: Card(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          '解码后的图像',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: _decodedImage!.existsSync()
                              ? Image.file(_decodedImage!)
                              : const Center(
                                  child: Text('图像文件不存在'),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
