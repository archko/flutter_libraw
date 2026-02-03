import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_libraw/flutter_libraw.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter LibRaw Example',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const RawImageViewer(),
    );
  }
}

class RawImageViewer extends StatefulWidget {
  const RawImageViewer({super.key});

  @override
  State<RawImageViewer> createState() => _RawImageViewerState();
}

class _RawImageViewerState extends State<RawImageViewer> {
  bool _isLoaded = false;
  bool _isProcessing = false;
  String _cameraMake = '';
  String _cameraModel = '';
  File? _thumbnailImage;
  File? _selectedRawFile;

  @override
  void initState() {
    super.initState();
    _loadLibRaw();
  }

  Future<void> _loadLibRaw() async {
    try {
      // 获取库文件路径
      String libraryName = determineLibraryName();
      File libFile;
      
      if (Platform.isAndroid) {
        // 在Android上，尝试从应用目录加载
        final appDir = await getApplicationSupportDirectory();
        libFile = File('${appDir.path}/$libraryName');
        
        // 如果库文件不存在，尝试从assets复制
        if (!libFile.existsSync()) {
          // 在实际项目中，需要将库文件放在assets目录并复制到应用目录
          // 这里简化处理，直接使用默认路径
          return;
        }
      } else {
        // 在其他平台上使用项目中的库文件
        libFile = File('../libraw/$libraryName');
      }

      bool loaded = await loadLibRaw(libFile);
      setState(() {
        _isLoaded = loaded;
      });
    } catch (e) {
      print('Error loading libraw: $e');
      setState(() {
        _isLoaded = false;
      });
    }
  }

  Future<void> _pickRawFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['cr2', 'nef', 'arw', 'dng', 'raw'],
      );

      if (result != null) {
        setState(() {
          _selectedRawFile = File(result.files.single.path!);
        });
        _processRawFile();
      }
    } catch (e) {
      print('Error picking file: $e');
    }
  }

  Future<void> _processRawFile() async {
    if (!_isLoaded || _selectedRawFile == null) return;

    setState(() {
      _isProcessing = true;
      _cameraMake = '';
      _cameraModel = '';
      _thumbnailImage = null;
    });

    try {
      Pointer<libraw_data_t> ptr = flutterLibRawBindings.libraw_init(0);
      int result = flutterLibRawBindings.libraw_open_file(
          ptr, _selectedRawFile!.absolute.path.toNativeUtf8().cast());

      if (result != 0) {
        print('Failed to open raw file: ${_selectedRawFile!.path}');
      } else {
        // 获取相机信息
        setState(() {
          _cameraMake = arrayToString(ptr.ref.idata.make);
          _cameraModel = arrayToString(ptr.ref.idata.model);
        });

        // 提取缩略图
        flutterLibRawBindings.libraw_unpack_thumb(ptr);
        
        Directory tempDir = await getTemporaryDirectory();
        File thumbnailFile = File('${tempDir.path}/thumbnail.jpg');
        
        await thumbnailFile.writeAsBytes(pointerToUint8List(
            ptr.ref.thumbnail.thumb, ptr.ref.thumbnail.tlength));

        setState(() {
          _thumbnailImage = thumbnailFile;
        });

        flutterLibRawBindings.libraw_close(ptr);
      }
    } catch (e) {
      print('Error processing raw file: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter LibRaw Example'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                _isLoaded ? 'LibRaw Loaded Successfully' : 'Failed to Load LibRaw',
                style: TextStyle(
                  color: _isLoaded ? Colors.green : Colors.red,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _pickRawFile,
                child: const Text('Select RAW File'),
              ),
              const SizedBox(height: 20),
              if (_isProcessing) const CircularProgressIndicator(),
              if (_cameraMake.isNotEmpty)
                Text('Camera Make: $_cameraMake'),
              if (_cameraModel.isNotEmpty)
                Text('Camera Model: $_cameraModel'),
              const SizedBox(height: 20),
              if (_thumbnailImage != null)
                Expanded(
                  child: Image.file(_thumbnailImage!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}