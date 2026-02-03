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

      try {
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
          setState(() {
            _isProcessing = false;
            _processingStatus = '处理图像失败';
          });
          return;
        }

        setState(() {
          _processingStatus = '正在获取图像数据...';
        });

        // 直接从内存获取图像数据
        final errorCodePtr = calloc<Int>();
        final processedImagePtr = flutterLibRawBindings.libraw_dcraw_make_mem_image(ptr, errorCodePtr);
        final errorCode = errorCodePtr.value;
        calloc.free(errorCodePtr);

        if (processedImagePtr == nullptr || errorCode != 0) {
          print('Failed to get memory image, error code: $errorCode');
          setState(() {
            _isProcessing = false;
            _processingStatus = '获取图像数据失败: $errorCode';
          });
          return;
        }

        try {
          setState(() {
            _processingStatus = '正在转换图像格式...';
          });

          // 获取图像信息
          final processedImage = processedImagePtr.ref;
          final imageWidth = processedImage.width;
          final imageHeight = processedImage.height;
          final imageColors = processedImage.colors;
          final dataSize = processedImage.data_size;
          
          print('Processed image info:');
          print('  Width: $imageWidth');
          print('  Height: $imageHeight');
          print('  Colors: $imageColors');
          print('  Data size: $dataSize');
          print('  Type: ${processedImage.type}');
          print('  Bits: ${processedImage.bits}');

          // 获取图像数据 - 使用unsafe pointer操作
          final dataPtr = processedImagePtr.cast<Uint8>().elementAt(
            // 计算data字段的偏移量：type(4) + height(2) + width(2) + colors(2) + bits(2) + data_size(4) = 16字节
            16
          );
          final imageDataPtr = pointerToUint8List(dataPtr, dataSize);
          
          print('Image data length: ${imageDataPtr.length}');

          // 创建Flutter Image对象
          final image = img.Image(width: imageWidth, height: imageHeight);
          
          // 根据颜色通道数处理像素数据
          if (imageColors == 3) {
            // RGB格式
            for (int y = 0; y < imageHeight; y++) {
              for (int x = 0; x < imageWidth; x++) {
                final pixelIndex = (y * imageWidth + x) * 3;
                if (pixelIndex + 2 < imageDataPtr.length) {
                  final r = imageDataPtr[pixelIndex];
                  final g = imageDataPtr[pixelIndex + 1];
                  final b = imageDataPtr[pixelIndex + 2];
                  image.setPixelRgb(x, y, r, g, b);
                }
              }
            }
          } else if (imageColors == 4) {
            // RGBA格式
            for (int y = 0; y < imageHeight; y++) {
              for (int x = 0; x < imageWidth; x++) {
                final pixelIndex = (y * imageWidth + x) * 4;
                if (pixelIndex + 3 < imageDataPtr.length) {
                  final r = imageDataPtr[pixelIndex];
                  final g = imageDataPtr[pixelIndex + 1];
                  final b = imageDataPtr[pixelIndex + 2];
                  final a = imageDataPtr[pixelIndex + 3];
                  image.setPixelRgba(x, y, r, g, b, a);
                }
              }
            }
          } else {
            print('Unsupported color format: $imageColors channels');
            setState(() {
              _isProcessing = false;
              _processingStatus = '不支持的颜色格式: $imageColors 通道';
            });
            return;
          }

          // 编码为JPEG
          final jpegBytes = img.encodeJpg(image, quality: 85);
          print('JPEG encoded, size: ${jpegBytes.length} bytes');
          
          // 保存到临时文件用于显示
          Directory tempDir = await getTemporaryDirectory();
          File jpegFile = File('${tempDir.path}/decoded_${DateTime.now().millisecondsSinceEpoch}.jpg');
          await jpegFile.writeAsBytes(jpegBytes);
          
          print('JPEG saved to: ${jpegFile.path}');

          setState(() {
            _decodedImage = jpegFile;
            _isProcessing = false;
            _processingStatus = '解码完成！';
          });

        } finally {
          // 清理内存图像
          flutterLibRawBindings.libraw_dcraw_clear_mem(processedImagePtr);
        }

      } finally {
        // 清理LibRaw
        flutterLibRawBindings.libraw_close(ptr);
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
