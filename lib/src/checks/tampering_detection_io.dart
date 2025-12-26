import 'dart:io';

/// Hooking files to check
const List<String> _hookingFiles = [
  '/system/lib/libxposed_art.so',
  '/system/framework/XposedBridge.jar',
  '/data/adb/lspd',
];

/// Check for hooking files (IO implementation)
Future<List<String>> checkHookingFiles() async {
  final List<String> detected = [];

  for (final path in _hookingFiles) {
    try {
      if (await File(path).exists()) {
        detected.add('Hooking file: $path');
      }
    } catch (_) {}
  }

  return detected;
}

/// Detect Frida by checking ports and memory maps (IO implementation)
Future<bool> detectFridaIO() async {
  // Check Frida ports
  final ports = [27042, 27043];
  for (final port in ports) {
    try {
      final socket = await Socket.connect(
        '127.0.0.1',
        port,
        timeout: const Duration(milliseconds: 500),
      );
      await socket.close();
      return true;
    } catch (_) {}
  }

  // Check memory maps on Android
  try {
    final mapsFile = File('/proc/self/maps');
    if (await mapsFile.exists()) {
      final content = await mapsFile.readAsString();
      if (content.contains('frida') || content.contains('gadget')) {
        return true;
      }
    }
  } catch (_) {}

  return false;
}

/// Detect Substrate on iOS (IO implementation)
Future<bool> detectSubstrateIO() async {
  final paths = [
    '/Library/MobileSubstrate/MobileSubstrate.dylib',
    '/usr/lib/substrate',
  ];

  for (final path in paths) {
    try {
      if (await File(path).exists()) {
        return true;
      }
    } catch (_) {}
  }

  return false;
}
