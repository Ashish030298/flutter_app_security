import 'package:flutter/foundation.dart';
import '../security_result.dart';
import '../platform_helper.dart';

// Conditional imports for platform-specific checks
import 'debug_detection_io.dart'
    if (dart.library.html) 'debug_detection_stub.dart' as impl;

/// Debug mode and debugger attachment detection
class DebugDetection {
  /// Check if app is running in debug mode
  static CheckResult isDebugMode() {
    final List<String> indicators = [];

    // Check Flutter's debug mode flag
    if (kDebugMode) {
      indicators.add('Flutter debug mode enabled');
    }

    // Check release mode
    if (!kReleaseMode) {
      indicators.add('Not running in release mode');
    }

    // Check profile mode
    if (kProfileMode) {
      indicators.add('Profile mode enabled');
    }

    // Check assertions
    bool assertionsEnabled = false;
    assert(() {
      assertionsEnabled = true;
      return true;
    }());
    if (assertionsEnabled) {
      indicators.add('Assertions enabled');
    }

    // Platform-specific checks (only on mobile)
    if (!kIsWeb && PlatformHelper.isMobile) {
      if (PlatformHelper.isAndroid) {
        impl.checkAndroidDebug(indicators);
      } else if (PlatformHelper.isIOS) {
        impl.checkiOSDebug(indicators);
      }
    }

    if (kDebugMode || !kReleaseMode) {
      return CheckResult.fail(
        'Debug mode detected',
        indicators: indicators,
      );
    }

    return CheckResult.pass();
  }

  /// Check if a debugger is currently attached
  static Future<bool> isDebuggerAttached() async {
    if (kIsWeb || !PlatformHelper.isMobile) {
      return kDebugMode;
    }

    final attached = await impl.checkDebuggerAttached();
    return attached || kDebugMode;
  }
}
