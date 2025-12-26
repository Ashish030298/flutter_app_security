import 'dart:io';

/// Check if current platform is Android (IO implementation)
bool isAndroidPlatform() {
  return Platform.isAndroid;
}

/// Check if current platform is iOS (IO implementation)
bool isIOSPlatform() {
  return Platform.isIOS;
}

/// Check if current platform is macOS (IO implementation)
bool isMacOSPlatform() {
  return Platform.isMacOS;
}

/// Check if current platform is Windows (IO implementation)
bool isWindowsPlatform() {
  return Platform.isWindows;
}

/// Check if current platform supports screen protection (IO implementation)
bool supportsScreenProtection() {
  return Platform.isAndroid ||
      Platform.isIOS ||
      Platform.isMacOS ||
      Platform.isWindows;
}
