import 'dart:io';

/// Check for QEMU files (IO implementation)
Future<List<String>> checkQemuFiles() async {
  final List<String> indicators = [];
  final qemuFiles = ['/dev/socket/qemud', '/dev/qemu_pipe'];

  for (final path in qemuFiles) {
    try {
      if (await File(path).exists()) {
        indicators.add('QEMU file found: $path');
      }
    } catch (_) {}
  }

  return indicators;
}

/// Check iOS simulator environment (IO implementation)
bool checkSimulatorEnvironment() {
  try {
    final envVars = Platform.environment;
    return envVars.containsKey('SIMULATOR_DEVICE_NAME');
  } catch (_) {
    return false;
  }
}

/// Get current platform name (IO implementation)
String getPlatformName() {
  return Platform.operatingSystem;
}
