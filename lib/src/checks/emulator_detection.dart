import 'package:flutter/foundation.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../security_result.dart';
import '../platform_helper.dart';

// Conditional imports for platform-specific checks
import 'emulator_detection_io.dart' if (dart.library.html) 'emulator_detection_stub.dart' as impl;

/// Emulator and Simulator detection for Android and iOS
class EmulatorDetection {
  static EmulatorDetection? _instance;

  /// Get the singleton instance
  static EmulatorDetection get instance => _instance ??= EmulatorDetection._();

  EmulatorDetection._();

  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  bool _isInitialized = false;

  /// Known emulator indicators
  static const List<String> _emulatorModels = [
    'sdk',
    'google_sdk',
    'emulator',
    'android sdk',
    'goldfish',
    'ranchu',
    'vbox86',
    'nox',
    'bluestacks',
    'genymotion',
  ];

  static const List<String> _emulatorProducts = [
    'sdk',
    'sdk_x86',
    'sdk_google',
    'google_sdk',
    'sdk_gphone',
    'vbox86p',
    'emulator',
    'simulator',
  ];

  /// Initialize the emulator detection module
  Future<void> initialize() async {
    _isInitialized = true;
    debugPrint('[EmulatorDetection] Initialized');
  }

  /// Check if running on emulator/simulator
  Future<CheckResult> isEmulator() async {
    // Skip checks for web and desktop platforms
    if (kIsWeb || PlatformHelper.isDesktop) {
      return CheckResult.pass();
    }

    try {
      if (PlatformHelper.isAndroid) {
        return await _checkAndroidEmulator();
      } else if (PlatformHelper.isIOS) {
        return await _checkiOSSimulator();
      }
    } catch (e) {
      debugPrint('[EmulatorDetection] Error: $e');
    }

    return CheckResult.pass();
  }

  Future<CheckResult> _checkAndroidEmulator() async {
    final androidInfo = await _deviceInfo.androidInfo;
    final List<String> indicators = [];

    // Most reliable check
    if (!androidInfo.isPhysicalDevice) {
      indicators.add('Device reports as non-physical');
    }

    // Check model
    final model = androidInfo.model.toLowerCase();
    for (final indicator in _emulatorModels) {
      if (model.contains(indicator)) {
        indicators.add('Emulator model: ${androidInfo.model}');
        break;
      }
    }

    // Check product
    final product = androidInfo.product.toLowerCase();
    for (final indicator in _emulatorProducts) {
      if (product.contains(indicator)) {
        indicators.add('Emulator product: ${androidInfo.product}');
        break;
      }
    }

    // Check fingerprint
    final fingerprint = androidInfo.fingerprint.toLowerCase();
    if (fingerprint.contains('generic') || fingerprint.contains('unknown')) {
      indicators.add('Generic fingerprint detected');
    }

    // Check for QEMU files using platform-specific implementation
    final qemuIndicators = await impl.checkQemuFiles();
    indicators.addAll(qemuIndicators);

    if (!androidInfo.isPhysicalDevice || indicators.length >= 2) {
      return CheckResult.fail(
        'Emulator detected',
        indicators: indicators,
      );
    }

    return CheckResult.pass();
  }

  Future<CheckResult> _checkiOSSimulator() async {
    final iosInfo = await _deviceInfo.iosInfo;
    final List<String> indicators = [];

    if (!iosInfo.isPhysicalDevice) {
      indicators.add('Device reports as simulator');
    }

    if (iosInfo.model.toLowerCase().contains('simulator')) {
      indicators.add('Simulator model detected');
    }

    // Check environment variables using platform-specific implementation
    if (impl.checkSimulatorEnvironment()) {
      indicators.add('Simulator environment detected');
    }

    if (!iosInfo.isPhysicalDevice) {
      return CheckResult.fail(
        'Simulator detected',
        indicators: indicators,
      );
    }

    return CheckResult.pass();
  }

  /// Get device details for logging
  Future<Map<String, dynamic>> getDeviceDetails() async {
    if (kIsWeb) return {'platform': 'web'};

    try {
      if (PlatformHelper.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        return {
          'platform': 'android',
          'model': info.model,
          'manufacturer': info.manufacturer,
          'isPhysicalDevice': info.isPhysicalDevice,
        };
      } else if (PlatformHelper.isIOS) {
        final info = await _deviceInfo.iosInfo;
        return {
          'platform': 'ios',
          'model': info.model,
          'isPhysicalDevice': info.isPhysicalDevice,
        };
      } else if (PlatformHelper.isDesktop) {
        return {'platform': PlatformHelper.platformName};
      }
    } catch (e) {
      debugPrint('[EmulatorDetection] Error getting device details: $e');
    }

    return {'platform': impl.getPlatformName()};
  }
}
