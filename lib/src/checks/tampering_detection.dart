import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import '../security_result.dart';
import '../platform_helper.dart';

// Conditional imports for platform-specific checks
import 'tampering_detection_io.dart'
    if (dart.library.html) 'tampering_detection_stub.dart' as impl;

/// App tampering and integrity detection
class TamperingDetection {
  static TamperingDetection? _instance;

  /// Get the singleton instance
  static TamperingDetection get instance =>
      _instance ??= TamperingDetection._();

  TamperingDetection._();

  static const MethodChannel _channel =
      MethodChannel('flutter_app_security/tampering');

  List<String> _allowedSignatures = [];

  /// Known hooking framework indicators
  static const List<String> _hookingPackages = [
    'de.robv.android.xposed',
    'de.robv.android.xposed.installer',
    'com.saurik.substrate',
    'org.meowcat.edxposed.manager',
    'org.lsposed.manager',
  ];

  /// Initialize with allowed signatures
  Future<void> initialize({List<String> allowedSignatures = const []}) async {
    _allowedSignatures = allowedSignatures;
    debugPrint('[TamperingDetection] Initialized');
  }

  /// Check if app has been tampered with
  Future<CheckResult> isAppTampered() async {
    // Skip checks for web and desktop
    if (kIsWeb || PlatformHelper.isDesktop) {
      return CheckResult.pass();
    }

    final List<String> indicators = [];

    try {
      if (PlatformHelper.isAndroid) {
        // Check signature
        if (_allowedSignatures.isNotEmpty) {
          final signature = await _getAppSignature();
          if (signature != null && !_allowedSignatures.contains(signature)) {
            indicators.add('Signature mismatch');
          }
        }

        // Check debug certificate
        try {
          final isDebug =
              await _channel.invokeMethod<bool>('isDebugCertificate');
          if (isDebug == true) {
            indicators.add('Debug certificate detected');
          }
        } catch (_) {}

        // Check installer
        try {
          final installer =
              await _channel.invokeMethod<String>('getInstallerPackage');
          final legitInstallers = [
            'com.android.vending',
            'com.google.android.packageinstaller',
            null,
          ];
          if (installer != null && !legitInstallers.contains(installer)) {
            indicators.add('Unknown installer: $installer');
          }
        } catch (_) {}
      } else if (PlatformHelper.isIOS) {
        // Check code signature
        try {
          final valid =
              await _channel.invokeMethod<bool>('verifyCodeSignature');
          if (valid == false) {
            indicators.add('Code signature invalid');
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('[TamperingDetection] Error: $e');
    }

    if (indicators.isNotEmpty) {
      return CheckResult.fail(
        'App tampering detected',
        indicators: indicators,
      );
    }

    return CheckResult.pass();
  }

  /// Detect hooking frameworks (Frida, Xposed, etc.)
  Future<CheckResult> detectHookingFrameworks() async {
    // Skip checks for web and desktop
    if (kIsWeb || PlatformHelper.isDesktop) {
      return CheckResult.pass();
    }

    final List<String> detected = [];

    try {
      if (PlatformHelper.isAndroid) {
        // Check for Xposed
        if (await _detectXposed()) {
          detected.add('Xposed Framework');
        }

        // Check for Frida using platform-specific implementation
        if (await impl.detectFridaIO()) {
          detected.add('Frida');
        }

        // Check hooking files using platform-specific implementation
        final hookingFiles = await impl.checkHookingFiles();
        detected.addAll(hookingFiles);

        // Check hooking packages
        for (final pkg in _hookingPackages) {
          if (await _isPackageInstalled(pkg)) {
            detected.add('Hooking package: $pkg');
          }
        }
      } else if (PlatformHelper.isIOS) {
        // Check for Frida
        if (await impl.detectFridaIO()) {
          detected.add('Frida');
        }

        // Check for Substrate using platform-specific implementation
        if (await impl.detectSubstrateIO()) {
          detected.add('Cydia Substrate');
        }
      }
    } catch (e) {
      debugPrint('[TamperingDetection] Hooking detection error: $e');
    }

    if (detected.isNotEmpty) {
      return CheckResult.fail(
        'Hooking frameworks detected',
        indicators: detected,
      );
    }

    return CheckResult.pass();
  }

  Future<String?> _getAppSignature() async {
    try {
      return await _channel.invokeMethod<String>('getAppSignature');
    } catch (_) {
      return null;
    }
  }

  Future<bool> _detectXposed() async {
    // Check stack trace
    try {
      final stackTrace = StackTrace.current.toString();
      if (stackTrace.contains('de.robv.android.xposed') ||
          stackTrace.contains('XposedBridge')) {
        return true;
      }
    } catch (_) {}

    // Check packages
    for (final pkg in [
      'de.robv.android.xposed.installer',
      'org.lsposed.manager'
    ]) {
      if (await _isPackageInstalled(pkg)) {
        return true;
      }
    }

    return false;
  }

  Future<bool> _isPackageInstalled(String packageName) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'isPackageInstalled',
        {'packageName': packageName},
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Calculate SHA-256 checksum of bytes
  String calculateChecksum(List<int> bytes) {
    return sha256.convert(bytes).toString();
  }
}
