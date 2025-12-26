import 'security_result.dart';

/// Action to take when a security threat is detected
enum SecurityAction {
  /// Just log the threat, don't take any action
  log,

  /// Show a warning to the user but allow the app to continue
  warn,

  /// Block the app from running
  block,

  /// Use custom handling via callback
  custom,
}

/// Configuration for the security module
class SecurityConfig {
  /// Whether to check for rooted (Android) or jailbroken (iOS) devices
  final bool checkRootJailbreak;

  /// Whether to check if running on an emulator or simulator
  final bool checkEmulator;

  /// Whether to check if app is running in debug mode
  final bool checkDebugMode;

  /// Whether to check for app tampering and repackaging
  final bool checkTampering;

  /// Whether to enable SSL certificate pinning
  final bool enableSslPinning;

  /// Whether to prevent screenshots
  final bool preventScreenshot;

  /// Whether to prevent screen recording
  final bool preventScreenRecording;

  /// What action to take when a threat is detected
  final SecurityAction threatAction;

  /// Callback when a threat is detected (for custom handling)
  final void Function(SecurityCheckResult)? onThreatDetected;

  /// SHA-256 hashes of trusted SSL certificates for pinning
  final List<String> certificatePins;

  /// Allowed app signatures for tampering detection (SHA-256)
  final List<String> allowedSignatures;

  /// Creates a security configuration
  const SecurityConfig({
    this.checkRootJailbreak = true,
    this.checkEmulator = true,
    this.checkDebugMode = true,
    this.checkTampering = true,
    this.enableSslPinning = true,
    this.preventScreenshot = true,
    this.preventScreenRecording = true,
    this.threatAction = SecurityAction.warn,
    this.onThreatDetected,
    this.certificatePins = const [],
    this.allowedSignatures = const [],
  });

  /// Development-friendly configuration with all checks disabled
  ///
  /// Use this during development to avoid false positives from
  /// debug builds and emulators.
  factory SecurityConfig.development() {
    return const SecurityConfig(
      checkRootJailbreak: false,
      checkEmulator: false,
      checkDebugMode: false,
      checkTampering: false,
      enableSslPinning: false,
      preventScreenshot: false,
      preventScreenRecording: false,
      threatAction: SecurityAction.log,
    );
  }

  /// Production configuration with all security checks enabled
  ///
  /// Use this in production builds for maximum security.
  ///
  /// [certificatePins] - SHA-256 hashes of your server certificates
  /// [allowedSignatures] - SHA-256 hashes of your app signing certificates
  /// [onThreatDetected] - Callback for custom threat handling
  factory SecurityConfig.production({
    List<String> certificatePins = const [],
    List<String> allowedSignatures = const [],
    void Function(SecurityCheckResult)? onThreatDetected,
  }) {
    return SecurityConfig(
      checkRootJailbreak: true,
      checkEmulator: true,
      checkDebugMode: true,
      checkTampering: true,
      enableSslPinning: certificatePins.isNotEmpty,
      preventScreenshot: true,
      preventScreenRecording: true,
      threatAction: SecurityAction.block,
      certificatePins: certificatePins,
      allowedSignatures: allowedSignatures,
      onThreatDetected: onThreatDetected,
    );
  }

  /// Create a copy with modified values
  SecurityConfig copyWith({
    bool? checkRootJailbreak,
    bool? checkEmulator,
    bool? checkDebugMode,
    bool? checkTampering,
    bool? enableSslPinning,
    bool? preventScreenshot,
    bool? preventScreenRecording,
    SecurityAction? threatAction,
    void Function(SecurityCheckResult)? onThreatDetected,
    List<String>? certificatePins,
    List<String>? allowedSignatures,
  }) {
    return SecurityConfig(
      checkRootJailbreak: checkRootJailbreak ?? this.checkRootJailbreak,
      checkEmulator: checkEmulator ?? this.checkEmulator,
      checkDebugMode: checkDebugMode ?? this.checkDebugMode,
      checkTampering: checkTampering ?? this.checkTampering,
      enableSslPinning: enableSslPinning ?? this.enableSslPinning,
      preventScreenshot: preventScreenshot ?? this.preventScreenshot,
      preventScreenRecording:
          preventScreenRecording ?? this.preventScreenRecording,
      threatAction: threatAction ?? this.threatAction,
      onThreatDetected: onThreatDetected ?? this.onThreatDetected,
      certificatePins: certificatePins ?? this.certificatePins,
      allowedSignatures: allowedSignatures ?? this.allowedSignatures,
    );
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    return {
      'checkRootJailbreak': checkRootJailbreak,
      'checkEmulator': checkEmulator,
      'checkDebugMode': checkDebugMode,
      'checkTampering': checkTampering,
      'enableSslPinning': enableSslPinning,
      'preventScreenshot': preventScreenshot,
      'preventScreenRecording': preventScreenRecording,
      'threatAction': threatAction.name,
      'certificatePinsCount': certificatePins.length,
      'allowedSignaturesCount': allowedSignatures.length,
    };
  }
}
