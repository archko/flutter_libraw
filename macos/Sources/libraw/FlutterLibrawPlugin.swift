import AppKit
import FlutterMacOS
import ImageIO

public class FlutterLibrawPlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "flutter_libraw",
            binaryMessenger: registrar.messenger)
        let instance = FlutterLibrawPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if call.method == "decodeRawToJpg" {
            guard let args = call.arguments as? [String: Any],
                let path = args["path"] as? String
            else {
                result(FlutterError(code: "INVALID_ARGS", message: "路径缺失", details: nil))
                return
            }

            let url = URL(fileURLWithPath: path)

            // 1. 创建图像源 (支持 NEF, CR3, ARW, DNG 等)
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
                result(FlutterError(code: "DECODE_ERROR", message: "无法打开文件", details: nil))
                return
            }

            // 2. 解码选项
            let options: [CFString: Any] = [
                kCGImageSourceShouldAllowFloat: true,
                kCGImageSourceCreateThumbnailFromImageAlways: true,  // 强制生成全尺寸预览
                kCGImageSourceThumbnailMaxPixelSize: 0,  // 0 表示不限制尺寸，即原大
            ]

            // 3. 获取全尺寸图片
            guard let cgImage = CGImageSourceCreateImageAtIndex(source, 0, options as CFDictionary) else {
                result(FlutterError(code: "DECODE_ERROR", message: "系统无法解析此格式", details: nil))
                return
            }

            // 4. 将 CGImage 转换为高质量 JPEG 字节流
            let bitmapRep = NSBitmapImageRep(cgImage: cgImage)
            // 压缩质量 0.9
            if let jpgData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.9]) {
                result(FlutterStandardTypedData(bytes: jpgData))
            } else {
                result(FlutterError(code: "ENCODE_ERROR", message: "编码 JPEG 失败", details: nil))
            }
        }
    }
}
