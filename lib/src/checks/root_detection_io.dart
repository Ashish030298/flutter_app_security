import 'dart:io';

/// Known root indicators for Android
const List<String> _androidRootPaths = [
  '/system/app/Superuser.apk',
  '/system/xbin/su',
  '/system/bin/su',
  '/sbin/su',
  '/data/local/xbin/su',
  '/data/local/bin/su',
  '/data/local/su',
  '/su/bin/su',
  '/magisk/.core',
  '/sbin/.magisk',
  '/data/adb/magisk',
];

/// Known jailbreak indicators for iOS
const List<String> _iosJailbreakPaths = [
  '/Applications/Cydia.app',
  '/Applications/Sileo.app',
  '/Library/MobileSubstrate/MobileSubstrate.dylib',
  '/bin/bash',
  '/usr/sbin/sshd',
  '/etc/apt',
  '/private/var/lib/apt/',
  '/private/var/lib/cydia',
  '/usr/bin/ssh',
];

/// Check for Android root files (IO implementation)
Future<List<String>> checkAndroidRootFiles() async {
  final List<String> indicators = [];

  for (final path in _androidRootPaths) {
    try {
      if (await File(path).exists()) {
        indicators.add('Root binary: $path');
      }
    } catch (_) {}
  }

  return indicators;
}

/// Check for iOS jailbreak files (IO implementation)
Future<List<String>> checkiOSJailbreakFiles() async {
  final List<String> indicators = [];

  for (final path in _iosJailbreakPaths) {
    try {
      if (await File(path).exists()) {
        indicators.add('Jailbreak file: $path');
      }
    } catch (_) {}
  }

  return indicators;
}

/// Check for Frida port (IO implementation)
Future<bool> detectFridaPort() async {
  try {
    final socket = await Socket.connect(
      '127.0.0.1',
      27042,
      timeout: const Duration(seconds: 1),
    );
    await socket.close();
    return true;
  } catch (_) {
    return false;
  }
}
