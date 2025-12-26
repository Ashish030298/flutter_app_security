import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../security_result.dart';
import '../platform_helper.dart';

// Conditional imports for file/socket operations
import 'root_detection_io.dart' if (dart.library.html) 'root_detection_stub.dart' as impl;

/// Root and Jailbreak detection for Android and iOS
class RootDetection {
  static RootDetection? _instance;

  /// Get the singleton instance
  static RootDetection get instance => _instance ??= RootDetection._();

  RootDetection._();

  static const MethodChannel _channel = MethodChannel('flutter_app_security/root');

  bool _isInitialized = false;

  /// Initialize the root detection module
  Future<void> initialize() async {
    _isInitialized = true;
    debugPrint('[RootDetection] Initialized');
  }

  /// Check if device is rooted (Android) or jailbroken (iOS)
  Future<CheckResult> isDeviceCompromised() async {
    if (kIsWeb || PlatformHelper.isDesktop) {
      return CheckResult.pass();
    }

    try {
      if (PlatformHelper.isAndroid) {
        return await _checkAndroidRoot();
      } else if (PlatformHelper.isIOS) {
        return await _checkiOSJailbreak();
      }
    } catch (e) {
      debugPrint('[RootDetection] Error: $e');
    }

    return CheckResult.pass();
  }

  Future<CheckResult> _checkAndroidRoot() async {
    final List<String> indicators = [];

    // Check for root binaries using IO implementation
    final fileIndicators = await impl.checkAndroidRootFiles();
    indicators.addAll(fileIndicators);

    // Try native check
    try {
      final result = await _channel.invokeMethod<bool>('isRooted');
      if (result == true) {
        indicators.add('Native root check positive');
      }
    } catch (_) {}

    // Check build tags
    try {
      final result = await _channel.invokeMethod<bool>('checkBuildTags');
      if (result == true) {
        indicators.add('test-keys build detected');
      }
    } catch (_) {}

    if (indicators.isNotEmpty) {
      return CheckResult.fail(
        'Root indicators detected',
        indicators: indicators,
      );
    }

    return CheckResult.pass();
  }

  Future<CheckResult> _checkiOSJailbreak() async {
    final List<String> indicators = [];

    // Check for jailbreak files using IO implementation
    final fileIndicators = await impl.checkiOSJailbreakFiles();
    indicators.addAll(fileIndicators);

    // Try native check
    try {
      final result = await _channel.invokeMethod<bool>('isJailbroken');
      if (result == true) {
        indicators.add('Native jailbreak check positive');
      }
    } catch (_) {}

    // Check Cydia URL scheme
    try {
      final result = await _channel.invokeMethod<bool>('canOpenCydiaUrl');
      if (result == true) {
        indicators.add('Cydia URL scheme available');
      }
    } catch (_) {}

    if (indicators.isNotEmpty) {
      return CheckResult.fail(
        'Jailbreak indicators detected',
        indicators: indicators,
      );
    }

    return CheckResult.pass();
  }

  /// Check for Frida hooking framework
  Future<bool> detectFrida() async {
    if (kIsWeb || PlatformHelper.isDesktop) return false;
    return impl.detectFridaPort();
  }
}
