// Stub implementation for web platform

/// Check for Android root files (stub - returns empty on web)
Future<List<String>> checkAndroidRootFiles() async {
  return [];
}

/// Check for iOS jailbreak files (stub - returns empty on web)
Future<List<String>> checkiOSJailbreakFiles() async {
  return [];
}

/// Check for Frida port (stub - returns false on web)
Future<bool> detectFridaPort() async {
  return false;
}
