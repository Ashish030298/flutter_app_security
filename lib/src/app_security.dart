import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'security_config.dart';
import 'security_result.dart';
import 'checks/root_detection.dart';
import 'checks/emulator_detection.dart';
import 'checks/debug_detection.dart';
import 'checks/tampering_detection.dart';
import 'checks/ssl_pinning.dart';
import 'checks/screen_security.dart';
import 'platform_helper.dart';

/// Main security service for Flutter apps
///
/// This is a singleton that manages all security checks and protections.
///
/// ## Usage
///
/// ```dart
/// // Initialize
/// await AppSecurity.instance.initialize(SecurityConfig.production());
///
/// // Run checks
/// final result = await AppSecurity.instance.runSecurityChecks();
///
/// // Enable screen protection
/// await AppSecurity.instance.enableScreenSecurity();
/// ```
class AppSecurity {
  static AppSecurity? _instance;

  /// Get the singleton instance
  static AppSecurity get instance => _instance ??= AppSecurity._();

  AppSecurity._();

  SecurityConfig _config = const SecurityConfig();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  bool _isInitialized = false;
  SecurityCheckResult? _lastCheckResult;
  Timer? _periodicCheckTimer;

  /// Whether the security service has been initialized
  bool get isInitialized => _isInitialized;

  /// The last security check result, or null if no check has been run
  SecurityCheckResult? get lastCheckResult => _lastCheckResult;

  /// Whether the device/app is considered secure based on the last check
  bool get isSecure => _lastCheckResult?.isSecure ?? true;

  /// The current configuration
  SecurityConfig get config => _config;

  /// Initialize the security service
  ///
  /// Must be called before running any security checks.
  ///
  /// [config] - The security configuration to use
  Future<void> initialize(SecurityConfig config) async {
    _config = config;

    // Only initialize mobile-specific checks on mobile platforms
    if (PlatformHelper.isMobile) {
      if (_config.checkRootJailbreak) {
        await RootDetection.instance.initialize();
      }
      if (_config.checkEmulator) {
        await EmulatorDetection.instance.initialize();
      }
      if (_config.checkTampering) {
        await TamperingDetection.instance.initialize(
          allowedSignatures: _config.allowedSignatures,
        );
      }
    }

    // SSL Pinning works on all non-web platforms
    if (!kIsWeb &&
        _config.enableSslPinning &&
        _config.certificatePins.isNotEmpty) {
      await SslPinning.instance.initialize(
        certificatePins: _config.certificatePins,
      );
    }

    _isInitialized = true;
    debugPrint(
        '[AppSecurity] Initialized on ${PlatformHelper.platformName} with config: ${_config.toJson()}');
  }

  /// Run all configured security checks
  ///
  /// Returns a [SecurityCheckResult] with the results of all checks.
  Future<SecurityCheckResult> runSecurityChecks() async {
    if (!_isInitialized) {
      debugPrint(
          '[AppSecurity] Warning: Not initialized, returning secure result');
      return SecurityCheckResult.secure();
    }

    // Web and desktop have limited security checks
    if (kIsWeb) {
      return _runWebSecurityChecks();
    }

    if (PlatformHelper.isDesktop) {
      return _runDesktopSecurityChecks();
    }

    // Mobile security checks
    return _runMobileSecurityChecks();
  }

  /// Web-specific security checks
  Future<SecurityCheckResult> _runWebSecurityChecks() async {
    final List<SecurityThreat> threats = [];
    final Map<SecurityThreat, String> details = {};

    // Debug mode check works on web
    if (_config.checkDebugMode) {
      final result = DebugDetection.isDebugMode();
      if (!result.passed) {
        threats.add(SecurityThreat.debugMode);
        details[SecurityThreat.debugMode] = result.reason;
      }
    }

    final result = SecurityCheckResult(
      isSecure: threats.isEmpty,
      detectedThreats: threats,
      threatDetails: details,
    );

    _lastCheckResult = result;

    if (!result.isSecure) {
      await _handleThreats(result);
    }

    return result;
  }

  /// Desktop-specific security checks (macOS, Windows, Linux)
  Future<SecurityCheckResult> _runDesktopSecurityChecks() async {
    final List<SecurityThreat> threats = [];
    final Map<SecurityThreat, String> details = {};

    // Debug mode check
    if (_config.checkDebugMode) {
      final result = DebugDetection.isDebugMode();
      if (!result.passed) {
        threats.add(SecurityThreat.debugMode);
        details[SecurityThreat.debugMode] = result.reason;
      }
    }

    final result = SecurityCheckResult(
      isSecure: threats.isEmpty,
      detectedThreats: threats,
      threatDetails: details,
    );

    _lastCheckResult = result;

    if (!result.isSecure) {
      await _handleThreats(result);
    }

    return result;
  }

  /// Mobile-specific security checks (Android, iOS)
  Future<SecurityCheckResult> _runMobileSecurityChecks() async {
    final List<SecurityThreat> threats = [];
    final Map<SecurityThreat, String> details = {};

    // 1. Root/Jailbreak Detection
    if (_config.checkRootJailbreak) {
      final result = await RootDetection.instance.isDeviceCompromised();
      if (!result.passed) {
        if (PlatformHelper.isAndroid) {
          threats.add(SecurityThreat.rootedDevice);
          details[SecurityThreat.rootedDevice] = result.reason;
        } else if (PlatformHelper.isIOS) {
          threats.add(SecurityThreat.jailbrokenDevice);
          details[SecurityThreat.jailbrokenDevice] = result.reason;
        }
      }
    }

    // 2. Emulator Detection
    if (_config.checkEmulator) {
      final result = await EmulatorDetection.instance.isEmulator();
      if (!result.passed) {
        threats.add(SecurityThreat.emulator);
        details[SecurityThreat.emulator] = result.reason;
      }
    }

    // 3. Debug Mode Detection
    if (_config.checkDebugMode) {
      final result = DebugDetection.isDebugMode();
      if (!result.passed) {
        threats.add(SecurityThreat.debugMode);
        details[SecurityThreat.debugMode] = result.reason;
      }
    }

    // 4. Tampering Detection
    if (_config.checkTampering) {
      final tamperResult = await TamperingDetection.instance.isAppTampered();
      if (!tamperResult.passed) {
        threats.add(SecurityThreat.tamperedApp);
        details[SecurityThreat.tamperedApp] = tamperResult.reason;
      }

      final hookResult =
          await TamperingDetection.instance.detectHookingFrameworks();
      if (!hookResult.passed) {
        threats.add(SecurityThreat.hookingFramework);
        details[SecurityThreat.hookingFramework] = hookResult.reason;
      }
    }

    final result = SecurityCheckResult(
      isSecure: threats.isEmpty,
      detectedThreats: threats,
      threatDetails: details,
    );

    _lastCheckResult = result;

    if (!result.isSecure) {
      await _handleThreats(result);
    }

    return result;
  }

  /// Handle detected security threats
  Future<void> _handleThreats(SecurityCheckResult result) async {
    debugPrint('[AppSecurity] Threats detected: ${result.detectedThreats}');

    // Log to secure storage (skip on web)
    if (!kIsWeb) {
      await _logSecurityEvent(result);
    }

    // Call custom callback if provided
    _config.onThreatDetected?.call(result);
  }

  /// Log security event to secure storage
  Future<void> _logSecurityEvent(SecurityCheckResult result) async {
    try {
      final key = 'security_event_${result.checkTime.millisecondsSinceEpoch}';
      final value = result.detectedThreats.map((t) => t.name).join(',');
      await _secureStorage.write(key: key, value: value);
    } catch (e) {
      debugPrint('[AppSecurity] Failed to log security event: $e');
    }
  }

  /// Enable screenshot and screen recording prevention
  ///
  /// This uses FLAG_SECURE on Android and secure text field overlay on iOS.
  /// On desktop platforms, this has limited effect.
  Future<void> enableScreenSecurity() async {
    if (kIsWeb) {
      debugPrint('[AppSecurity] Screen security not available on web');
      return;
    }

    if (_config.preventScreenshot || _config.preventScreenRecording) {
      await ScreenSecurity.instance.enableProtection(
        preventScreenshot: _config.preventScreenshot,
        preventRecording: _config.preventScreenRecording,
      );
    }
  }

  /// Disable screen security
  Future<void> disableScreenSecurity() async {
    if (kIsWeb) return;
    await ScreenSecurity.instance.disableProtection();
  }

  /// Start periodic security checks
  ///
  /// [interval] - How often to run checks (default: 5 minutes)
  void startPeriodicChecks({Duration interval = const Duration(minutes: 5)}) {
    _periodicCheckTimer?.cancel();
    _periodicCheckTimer = Timer.periodic(interval, (_) async {
      await runSecurityChecks();
    });
    debugPrint(
        '[AppSecurity] Started periodic checks every ${interval.inMinutes} minutes');
  }

  /// Stop periodic security checks
  void stopPeriodicChecks() {
    _periodicCheckTimer?.cancel();
    _periodicCheckTimer = null;
    debugPrint('[AppSecurity] Stopped periodic checks');
  }

  /// Get detailed device security information
  Future<Map<String, dynamic>> getSecurityInfo() async {
    final info = <String, dynamic>{
      'isInitialized': _isInitialized,
      'platform': PlatformHelper.platformName,
      'lastCheckTime': _lastCheckResult?.checkTime.toIso8601String(),
      'isSecure': isSecure,
      'detectedThreats':
          _lastCheckResult?.detectedThreats.map((t) => t.name).toList() ?? [],
      'config': _config.toJson(),
    };

    try {
      if (kIsWeb) {
        final webInfo = await _deviceInfo.webBrowserInfo;
        info['device'] = {
          'platform': 'Web',
          'browserName': webInfo.browserName.name,
          'userAgent': webInfo.userAgent,
        };
      } else if (PlatformHelper.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        info['device'] = {
          'platform': 'Android',
          'model': androidInfo.model,
          'manufacturer': androidInfo.manufacturer,
          'securityPatch': androidInfo.version.securityPatch,
          'isPhysicalDevice': androidInfo.isPhysicalDevice,
          'sdkInt': androidInfo.version.sdkInt,
        };
      } else if (PlatformHelper.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        info['device'] = {
          'platform': 'iOS',
          'model': iosInfo.model,
          'systemVersion': iosInfo.systemVersion,
          'isPhysicalDevice': iosInfo.isPhysicalDevice,
        };
      } else if (PlatformHelper.isMacOS) {
        final macInfo = await _deviceInfo.macOsInfo;
        info['device'] = {
          'platform': 'macOS',
          'model': macInfo.model,
          'computerName': macInfo.computerName,
          'osRelease': macInfo.osRelease,
        };
      } else if (PlatformHelper.isWindows) {
        final winInfo = await _deviceInfo.windowsInfo;
        info['device'] = {
          'platform': 'Windows',
          'computerName': winInfo.computerName,
          'productName': winInfo.productName,
        };
      } else if (PlatformHelper.isLinux) {
        final linuxInfo = await _deviceInfo.linuxInfo;
        info['device'] = {
          'platform': 'Linux',
          'name': linuxInfo.name,
          'prettyName': linuxInfo.prettyName,
        };
      }
    } catch (e) {
      debugPrint('[AppSecurity] Failed to get device info: $e');
      info['device'] = {
        'platform': PlatformHelper.platformName,
        'error': e.toString()
      };
    }

    return info;
  }

  /// Dispose resources
  void dispose() {
    stopPeriodicChecks();
    _instance = null;
    _isInitialized = false;
  }

  /// Reset the singleton (for testing)
  @visibleForTesting
  static void reset() {
    _instance?.dispose();
    _instance = null;
  }
}

/// Widget that wraps content with security checks
///
/// Shows [blockedWidget] if security checks fail.
class SecureApp extends StatefulWidget {
  /// The main app content
  final Widget child;

  /// Widget to show when security checks fail
  final Widget? blockedWidget;

  /// Whether to run security checks when the widget mounts
  final bool checkOnMount;

  /// Creates a secure app wrapper
  const SecureApp({
    super.key,
    required this.child,
    this.blockedWidget,
    this.checkOnMount = true,
  });

  @override
  State<SecureApp> createState() => _SecureAppState();
}

class _SecureAppState extends State<SecureApp> {
  bool _isSecure = true;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    if (widget.checkOnMount) {
      _runSecurityCheck();
    } else {
      _isChecking = false;
    }
  }

  Future<void> _runSecurityCheck() async {
    final result = await AppSecurity.instance.runSecurityChecks();
    if (mounted) {
      setState(() {
        _isSecure = result.isSecure;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isChecking) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (!_isSecure && widget.blockedWidget != null) {
      return widget.blockedWidget!;
    }

    return widget.child;
  }
}

/// Default widget to show when security checks fail
class SecurityBlockedScreen extends StatelessWidget {
  /// The detected threats
  final List<SecurityThreat> threats;

  /// Callback when retry is pressed
  final VoidCallback? onRetry;

  /// Creates a security blocked screen
  const SecurityBlockedScreen({
    super.key,
    required this.threats,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.red.shade50,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.security,
                    size: 80,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Security Alert',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'This app cannot run on this device due to security concerns.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  ...threats.map((threat) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.warning,
                                color: Colors.orange, size: 20),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                SecurityCheckResult.getThreatDescription(
                                    threat),
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      )),
                  if (onRetry != null) ...[
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: onRetry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
