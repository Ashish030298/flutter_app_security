import 'dart:io';

/// Check Android-specific debug indicators
void checkAndroidDebug(List<String> indicators) {
  try {
    final statusFile = File('/proc/self/status');
    if (statusFile.existsSync()) {
      final content = statusFile.readAsStringSync();
      final match = RegExp(r'TracerPid:\s*(\d+)').firstMatch(content);
      if (match != null) {
        final tracerPid = int.tryParse(match.group(1) ?? '0') ?? 0;
        if (tracerPid > 0) {
          indicators.add('Debugger attached (TracerPid: $tracerPid)');
        }
      }
    }
  } catch (_) {}
}

/// Check iOS-specific debug indicators
void checkiOSDebug(List<String> indicators) {
  try {
    final envVars = Platform.environment;
    if (envVars.containsKey('XCODE_PRODUCT_BUILD_VERSION')) {
      indicators.add('Xcode environment detected');
    }
  } catch (_) {}
}

/// Check if debugger is attached
Future<bool> checkDebuggerAttached() async {
  try {
    if (Platform.isAndroid) {
      final statusFile = File('/proc/self/status');
      if (await statusFile.exists()) {
        final content = await statusFile.readAsString();
        final match = RegExp(r'TracerPid:\s*(\d+)').firstMatch(content);
        if (match != null) {
          final tracerPid = int.tryParse(match.group(1) ?? '0') ?? 0;
          return tracerPid > 0;
        }
      }
    }
  } catch (_) {}
  return false;
}
