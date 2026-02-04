import Flutter
import UIKit

public class FlutterLibrawPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "flutter_libraw", binaryMessenger: registrar.messenger())
        let instance = FlutterLibrawPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if call.method == "decodeRawToJpg" {
            guard let args = call.arguments as? [String: Any],
                let path = args["path"] as? String
            else {
                result(FlutterError(code: "INVALID_ARGS", message: "Path is missing", detail: nil))
                return
            }

            let url = URL(fileURLWithPath: path)
            // 1. 创建图像源
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
                result(FlutterError(code: "DECODE_ERROR", message: "无法创建图像源", detail: nil))
                return
            }

            // 2. 设置解码参数：全尺寸解码，允许浮点运算以获取高质量
            let options: [CFString: Any] = [
                kCGImageSourceShouldCache: true,
                kCGImageSourceShouldAllowFloat: true,
            ]

            guard let cgImage = CGImageSourceCreateImageAtIndex(source, 0, options as CFDictionary) else {
                result(FlutterError(code: "DECODE_ERROR", message: "解码失败", detail: nil))
                return
            }

            // 3. 转成 UIImage 并压成高质量 JPEG
            let uiImage = UIImage(cgImage: cgImage)
            if let jpgData = uiImage.jpegData(compressionQuality: 0.9) {
                result(FlutterStandardTypedData(bytes: jpgData))
            } else {
                result(FlutterError(code: "ENCODE_ERROR", message: "JPEG 编码失败", detail: nil))
            }
        }
    }
}
