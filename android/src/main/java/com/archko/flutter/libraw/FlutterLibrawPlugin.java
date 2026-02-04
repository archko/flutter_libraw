package com.archko.flutter.libraw;

import androidx.annotation.NonNull;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;

import java.io.ByteArrayOutputStream;
import java.io.File;

/**
 * FlutterLibrawPlugin
 */
public class FlutterLibrawPlugin implements FlutterPlugin, MethodCallHandler {
    /// The MethodChannel that will the communication between Flutter and native Android
    ///
    /// This local reference serves to register the plugin with the Flutter Engine and unregister it
    /// when the Flutter Engine is detached from the Activity
    private MethodChannel channel;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding flutterPluginBinding) {
        channel = new MethodChannel(flutterPluginBinding.getBinaryMessenger(), "flutter_libraw");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        if (call.method.equals("decodeRawToJpg")) {
            String path = call.argument("path");

            if (path == null) {
                result.error("INVALID_ARGS", "Path is null", null);
                return;
            }

            try {
                // 1. 配置解码选项
                BitmapFactory.Options options = new BitmapFactory.Options();
                options.inPreferredConfig = Bitmap.Config.ARGB_8888;
                options.inMutable = true;

                // 如果你担心全尺寸图片太大导致 OOM，可以增加以下设置（可选）
                // options.inSampleSize = 1; // 1表示原图，2表示宽高减半

                // 调用 Android 系统底层解码 (WIC/ISP 硬件加速)
                Bitmap bitmap = BitmapFactory.decodeFile(path, options);

                if (bitmap != null) {
                    // 2. 将 Bitmap 转换为 JPEG 字节数组
                    ByteArrayOutputStream stream = new ByteArrayOutputStream();
                    // 质量设为 90，兼顾清晰度和传输速度
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 90, stream);
                    byte[] byteArray = stream.toByteArray();

                    // 关键：立即回收原生内存，避免荣耀 A20 这种机型内存溢出
                    bitmap.recycle();

                    // 将数据传回 Flutter
                    result.success(byteArray);
                } else {
                    // 如果 BitmapFactory 返回 null，说明系统内置解码器不支持该 RAW 格式
                    System.out.println("path:" + path);
                    result.error("DECODE_ERROR", "原生系统无法解码此格式", null);
                }
            } catch (Exception e) {
                result.error("EXCEPTION", e.getMessage(), null);
            }
        } else {
            result.notImplemented();
        }
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
    }
}
