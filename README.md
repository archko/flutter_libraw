# flutter_libraw

从Flutter_libraw插件fork的.但它的源码已经下架了.
这是一个Flutter 插件来读取camera RAW文件.
与Flutter_libraw相比,增加了一个系统插件读取raw的操作,充分利用现有系统ios/macos/android的解码能力,libraw解码相对要慢很多.

## 支持平台

当前支持 iOS, MacOs, Android, Windows, Linux

### iOS 支持
- native目录下运行build_ios.sh生成对应的ios依赖库,prebuild/下,复制到你的项目中.

### Android 支持  
- native目录下运行build_android.sh,然后prebuild/下,复制到你的项目中.

## 从源码编译
- cd native
- git clone github.com:LibRaw/LibRaw-cmake.git
- 下载LibRaw-0.22.0, 解压到native为LibRaw-0.22.0

- cd native
- ./build_android.sh 
- 复制 prebuilt/android/arm64-v8a/libraw.so 到 example/android/app/src/main/jniLibs/arm64-v8a/libraw.so
- cd example & flutter run

### ios
- 编译参考android
- ./build_ios.sh

### mac
- cd example
- flutter run -d macos 
- 如果遇到找不到dylib,export DYLD_LIBRARY_PATH=flutter_libraw/bin:$DYLD_LIBRARY_PATH

### win
- cd example
- flutter run -d windows
windows没有提供插件,依赖于libraw解码

## License

MIT License
