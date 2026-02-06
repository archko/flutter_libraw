#include "flutter_libraw_plugin.h"
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <string>
#include <vector>

// LibRaw C API declarations
extern "C" {
    typedef struct libraw_data_t libraw_data_t;
    libraw_data_t* libraw_init(int flags);
    int libraw_open_file(libraw_data_t* lr, const char* path);
    int libraw_unpack(libraw_data_t* lr);
    int libraw_dcraw_process(libraw_data_t* lr);
    struct libraw_processed_image_t {
        unsigned int type;
        unsigned short height;
        unsigned short width;
        unsigned short colors;
        unsigned short bits;
        unsigned int data_size;
        unsigned char data[1];
    };
    libraw_processed_image_t* libraw_dcraw_make_mem_image(libraw_data_t* lr, int* error_code);
    void libraw_dcraw_clear_mem(libraw_processed_image_t* image);
    void libraw_close(libraw_data_t* lr);
}

// Convert UTF-16 to UTF-8
std::string utf16_to_utf8(const std::wstring& utf16) {
    if (utf16.empty()) return std::string();
    
    int size_needed = WideCharToMultiByte(CP_UTF8, 0, &utf16[0], (int)utf16.size(), NULL, 0, NULL, NULL);
    std::string utf8(size_needed, 0);
    WideCharToMultiByte(CP_UTF8, 0, &utf16[0], (int)utf16.size(), &utf8[0], size_needed, NULL, NULL);
    return utf8;
}

// Convert Flutter string to UTF-8
std::string flutter_string_to_utf8(const flutter::EncodableValue& value) {
    if (std::holds_alternative<std::string>(value)) {
        return std::get<std::string>(value);
    } else if (std::holds_alternative<std::wstring>(value)) {
        return utf16_to_utf8(std::get<std::wstring>(value));
    }
    return std::string();
}

// Method handler for decodeRawToJpg
void HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
    
    if (method_call.method_name().compare("decodeRawToJpg") == 0) {
        const auto* args = std::get_if<flutter::EncodableMap>(method_call.arguments());
        
        if (!args) {
            result->Error("INVALID_ARGS", "Arguments must be a map");
            return;
        }
        
        auto path_it = args->find(flutter::EncodableValue("path"));
        if (path_it == args->end()) {
            result->Error("INVALID_ARGS", "Path is missing");
            return;
        }
        
        std::string path = flutter_string_to_utf8(path_it->second);
        if (path.empty()) {
            result->Error("INVALID_ARGS", "Path is empty");
            return;
        }
        
        // Convert to wide string for Windows API
        std::wstring wpath(path.begin(), path.end());
        
        // Check if file exists
        if (GetFileAttributesW(wpath.c_str()) == INVALID_FILE_ATTRIBUTES) {
            result->Error("FILE_NOT_FOUND", "File does not exist: " + path);
            return;
        }
        
        try {
            // Initialize LibRaw
            libraw_data_t* lr = libraw_init(0);
            if (!lr) {
                result->Error("INIT_ERROR", "Failed to initialize LibRaw");
                return;
            }
            
            // Open file
            int open_result = libraw_open_file(lr, path.c_str());
            if (open_result != 0) {
                libraw_close(lr);
                result->Error("OPEN_ERROR", "Failed to open file: " + std::to_string(open_result));
                return;
            }
            
            // Set processing parameters for speed
            lr->params.half_size = 1;  // Half size for faster processing
            lr->params.user_qual = 0;  // Linear interpolation for speed
            lr->params.four_color_rgb = 1;  // Reduce memory usage
            
            // Unpack and process
            int unpack_result = libraw_unpack(lr);
            if (unpack_result != 0) {
                libraw_close(lr);
                result->Error("UNPACK_ERROR", "Failed to unpack RAW data: " + std::to_string(unpack_result));
                return;
            }
            
            int process_result = libraw_dcraw_process(lr);
            if (process_result != 0) {
                libraw_close(lr);
                result->Error("PROCESS_ERROR", "Failed to process RAW data: " + std::to_string(process_result));
                return;
            }
            
            // Get camera info
            std::string make(lr->idata.make);
            std::string model(lr->idata.model);
            std::string camera_info = make + " " + model;
            
            // Create memory image
            int error_code = 0;
            libraw_processed_image_t* processed_image = libraw_dcraw_make_mem_image(lr, &error_code);
            
            if (!processed_image || error_code != 0) {
                libraw_close(lr);
                result->Error("IMAGE_ERROR", "Failed to create memory image: " + std::to_string(error_code));
                return;
            }
            
            // Convert to Flutter byte array
            std::vector<uint8_t> image_data(processed_image->data, 
                                          processed_image->data + processed_image->data_size);
            
            libraw_dcraw_clear_mem(processed_image);
            libraw_close(lr);
            
            // Create result map
            flutter::EncodableMap result_map;
            result_map[flutter::EncodableValue("imageBytes")] = flutter::EncodableValue(image_data);
            result_map[flutter::EncodableValue("cameraInfo")] = flutter::EncodableValue(camera_info);
            
            result->Success(flutter::EncodableValue(result_map));
            
        } catch (const std::exception& e) {
            result->Error("EXCEPTION", e.what());
        }
        
    } else {
        result->NotImplemented();
    }
}

void FlutterLibrawPluginRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
    
    auto channel =
        std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
            flutter::PluginRegistrarManager::GetInstance()
                ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar)
                ->messenger(),
            "flutter_libraw",
            &flutter::StandardMethodCodec::GetInstance());

    channel->SetMethodCallHandler(
        [](const auto& call, auto result) {
            HandleMethodCall(call, std::move(result));
        });
}