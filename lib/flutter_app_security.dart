/// Flutter App Security
///
/// A comprehensive Flutter security module providing multiple layers of
/// protection against common mobile app attacks.
///
/// ## Features
///
/// - **Root/Jailbreak Detection** - Detect compromised devices
/// - **Emulator Detection** - Prevent running on emulators/simulators
/// - **Debug Mode Detection** - Detect debugging and development tools
/// - **App Tampering Detection** - Detect repackaged or modified apps
/// - **Hooking Framework Detection** - Detect Frida, Xposed, etc.
/// - **SSL Pinning** - Prevent man-in-the-middle attacks
/// - **Screenshot Prevention** - Prevent screenshots and screen recording
///
/// ## Quick Start
///
/// ```dart
/// import 'package:flutter_app_security/flutter_app_security.dart';
///
/// void main() async {
///   // Initialize with configuration
///   await AppSecurity.instance.initialize(
///     SecurityConfig.production(),
///   );
///
///   // Run security checks
///   final result = await AppSecurity.instance.runSecurityChecks();
///
///   if (!result.isSecure) {
///     print('Threats detected: ${result.detectedThreats}');
///   }
///
///   runApp(MyApp());
/// }
/// ```
///
/// ## Configuration Options
///
/// ```dart
/// // Development (relaxed)
/// SecurityConfig.development()
///
/// // Production (strict)
/// SecurityConfig.production(
///   certificatePins: ['sha256/AAAA...'],
///   onThreatDetected: (result) => handleThreat(result),
/// )
///
/// // Custom
/// SecurityConfig(
///   checkRootJailbreak: true,
///   checkEmulator: true,
///   checkDebugMode: false, // Allow debug builds
///   preventScreenshot: true,
/// )
/// ```

library flutter_app_security;

export 'src/app_security.dart';
export 'src/security_config.dart';
export 'src/security_result.dart';
export 'src/checks/root_detection.dart';
export 'src/checks/emulator_detection.dart';
export 'src/checks/debug_detection.dart';
export 'src/checks/tampering_detection.dart';
export 'src/checks/ssl_pinning.dart';
export 'src/checks/screen_security.dart';
