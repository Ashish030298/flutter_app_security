#include "include/flutter_app_security/flutter_app_security_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <windows.h>
#include <memory>
#include <string>

namespace flutter_app_security {

class FlutterAppSecurityPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  FlutterAppSecurityPlugin();

  virtual ~FlutterAppSecurityPlugin();

  // Disallow copy and assign.
  FlutterAppSecurityPlugin(const FlutterAppSecurityPlugin&) = delete;
  FlutterAppSecurityPlugin& operator=(const FlutterAppSecurityPlugin&) = delete;

 private:
  void HandleScreenMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  void HandleTamperingMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // Screen protection methods
  void EnableScreenProtection(
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
  void DisableScreenProtection(
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  HWND main_window_ = nullptr;
  bool screen_protection_enabled_ = false;
};

void FlutterAppSecurityPlugin::RegisterWithRegistrar(
    flutter::PluginRegistrarWindows *registrar) {
  auto plugin = std::make_unique<FlutterAppSecurityPlugin>();

  // Screen security channel
  auto screen_channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "flutter_app_security/screen",
          &flutter::StandardMethodCodec::GetInstance());

  screen_channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto &call, auto result) {
        plugin_pointer->HandleScreenMethodCall(call, std::move(result));
      });

  // Tampering detection channel
  auto tampering_channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          registrar->messenger(), "flutter_app_security/tampering",
          &flutter::StandardMethodCodec::GetInstance());

  tampering_channel->SetMethodCallHandler(
      [plugin_pointer = plugin.get()](const auto &call, auto result) {
        plugin_pointer->HandleTamperingMethodCall(call, std::move(result));
      });

  registrar->AddPlugin(std::move(plugin));
}

FlutterAppSecurityPlugin::FlutterAppSecurityPlugin() {}

FlutterAppSecurityPlugin::~FlutterAppSecurityPlugin() {}

void FlutterAppSecurityPlugin::HandleScreenMethodCall(
    const flutter::MethodCall<flutter::EncodableValue> &method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (method_call.method_name().compare("enableScreenProtection") == 0) {
    EnableScreenProtection(std::move(result));
  } else if (method_call.method_name().compare("disableScreenProtection") == 0) {
    DisableScreenProtection(std::move(result));
  } else {
    result->NotImplemented();
  }
}

void FlutterAppSecurityPlugin::HandleTamperingMethodCall(
    const flutter::MethodCall<flutter::EncodableValue> &method_call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  // Windows tampering detection methods
  result->NotImplemented();
}

void FlutterAppSecurityPlugin::EnableScreenProtection(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  // Get the foreground window (Flutter app window)
  HWND hwnd = GetForegroundWindow();
  if (hwnd != nullptr) {
    // Use SetWindowDisplayAffinity to prevent screen capture
    // WDA_EXCLUDEFROMCAPTURE (0x00000011) - Windows 10 version 2004+
    // WDA_MONITOR (0x00000001) - Older Windows versions
    BOOL success = SetWindowDisplayAffinity(hwnd, WDA_EXCLUDEFROMCAPTURE);
    if (!success) {
      // Try older API
      success = SetWindowDisplayAffinity(hwnd, WDA_MONITOR);
    }

    if (success) {
      screen_protection_enabled_ = true;
      main_window_ = hwnd;
      result->Success(flutter::EncodableValue(true));
    } else {
      result->Success(flutter::EncodableValue(false));
    }
  } else {
    result->Success(flutter::EncodableValue(false));
  }
}

void FlutterAppSecurityPlugin::DisableScreenProtection(
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (main_window_ != nullptr) {
    BOOL success = SetWindowDisplayAffinity(main_window_, WDA_NONE);
    if (success) {
      screen_protection_enabled_ = false;
      result->Success(flutter::EncodableValue(true));
    } else {
      result->Success(flutter::EncodableValue(false));
    }
  } else {
    result->Success(flutter::EncodableValue(false));
  }
}

}  // namespace flutter_app_security

void FlutterAppSecurityPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  flutter_app_security::FlutterAppSecurityPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
