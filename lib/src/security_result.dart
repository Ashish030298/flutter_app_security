/// Security threat types that can be detected
enum SecurityThreat {
  /// Device has been rooted (Android)
  rootedDevice,

  /// Device has been jailbroken (iOS)
  jailbrokenDevice,

  /// App is running on an emulator or simulator
  emulator,

  /// App is running in debug mode
  debugMode,

  /// App has been tampered with or repackaged
  tamperedApp,

  /// Hooking framework detected (Frida, Xposed, etc.)
  hookingFramework,

  /// Unsafe network connection detected
  unsafeNetwork,

  /// Screen capture attempt detected
  screenCapture,
}

/// Result of a security check
class SecurityCheckResult {
  /// Whether the device/app is considered secure
  final bool isSecure;

  /// List of detected security threats
  final List<SecurityThreat> detectedThreats;

  /// Detailed information about each threat
  final Map<SecurityThreat, String> threatDetails;

  /// When the security check was performed
  final DateTime checkTime;

  /// Creates a new security check result
  SecurityCheckResult({
    required this.isSecure,
    required this.detectedThreats,
    required this.threatDetails,
    DateTime? checkTime,
  }) : checkTime = checkTime ?? DateTime.now();

  /// Creates a secure result with no threats
  factory SecurityCheckResult.secure() {
    return SecurityCheckResult(
      isSecure: true,
      detectedThreats: [],
      threatDetails: {},
    );
  }

  /// Get a human-readable description of a threat
  static String getThreatDescription(SecurityThreat threat) {
    switch (threat) {
      case SecurityThreat.rootedDevice:
        return 'This device has been rooted, which may compromise app security.';
      case SecurityThreat.jailbrokenDevice:
        return 'This device has been jailbroken, which may compromise app security.';
      case SecurityThreat.emulator:
        return 'App is running on an emulator or simulator.';
      case SecurityThreat.debugMode:
        return 'App is running in debug mode.';
      case SecurityThreat.tamperedApp:
        return 'App integrity check failed. The app may have been modified.';
      case SecurityThreat.hookingFramework:
        return 'A code hooking framework has been detected.';
      case SecurityThreat.unsafeNetwork:
        return 'The network connection may not be secure.';
      case SecurityThreat.screenCapture:
        return 'Screen capture or recording has been detected.';
    }
  }

  @override
  String toString() {
    if (isSecure) {
      return 'SecurityCheckResult: SECURE (checked at $checkTime)';
    }
    return 'SecurityCheckResult: ${detectedThreats.length} THREAT(S) DETECTED - '
        '${detectedThreats.map((t) => t.name).join(', ')} (checked at $checkTime)';
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    return {
      'isSecure': isSecure,
      'detectedThreats': detectedThreats.map((t) => t.name).toList(),
      'threatDetails': threatDetails.map((k, v) => MapEntry(k.name, v)),
      'checkTime': checkTime.toIso8601String(),
    };
  }
}

/// Result of a specific security check
class CheckResult {
  /// Whether the check passed (no threat detected)
  final bool passed;

  /// Description of what was found
  final String reason;

  /// Additional indicators or details
  final List<String> indicators;

  CheckResult({
    required this.passed,
    this.reason = '',
    this.indicators = const [],
  });

  /// Check passed with no issues
  factory CheckResult.pass() => CheckResult(passed: true);

  /// Check failed with a reason
  factory CheckResult.fail(String reason,
      {List<String> indicators = const []}) {
    return CheckResult(
      passed: false,
      reason: reason,
      indicators: indicators,
    );
  }
}
