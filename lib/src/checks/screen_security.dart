import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../platform_helper.dart';

/// Screenshot and Screen Recording Prevention
class ScreenSecurity {
  static ScreenSecurity? _instance;

  /// Get the singleton instance
  static ScreenSecurity get instance => _instance ??= ScreenSecurity._();

  ScreenSecurity._();

  static const MethodChannel _channel =
      MethodChannel('flutter_app_security/screen');

  bool _isEnabled = false;
  bool _preventScreenshot = false;
  bool _preventRecording = false;

  /// Whether screen protection is currently enabled
  bool get isEnabled => _isEnabled;

  /// Current protection status
  Map<String, bool> get status => {
        'isEnabled': _isEnabled,
        'preventScreenshot': _preventScreenshot,
        'preventRecording': _preventRecording,
      };

  /// Enable screen protection
  ///
  /// On Android: Uses FLAG_SECURE
  /// On iOS: Uses secure text field overlay technique
  /// On macOS/Windows: Uses native APIs
  /// On Web: Not supported
  Future<void> enableProtection({
    bool preventScreenshot = true,
    bool preventRecording = true,
  }) async {
    if (kIsWeb) {
      debugPrint('[ScreenSecurity] Not available on web');
      return;
    }

    _preventScreenshot = preventScreenshot;
    _preventRecording = preventRecording;

    try {
      if (PlatformHelper.isAndroid) {
        await _channel.invokeMethod('enableSecureFlag');
      } else if (PlatformHelper.isIOS) {
        await _channel.invokeMethod('enableScreenProtection', {
          'preventScreenshot': preventScreenshot,
          'preventRecording': preventRecording,
        });
      } else if (PlatformHelper.isMacOS || PlatformHelper.isWindows) {
        await _channel.invokeMethod('enableScreenProtection');
      }

      _isEnabled = true;
      debugPrint('[ScreenSecurity] Protection enabled');
    } catch (e) {
      debugPrint('[ScreenSecurity] Failed to enable: $e');
    }
  }

  /// Disable screen protection
  Future<void> disableProtection() async {
    if (kIsWeb) return;

    try {
      if (PlatformHelper.isAndroid) {
        await _channel.invokeMethod('disableSecureFlag');
      } else {
        await _channel.invokeMethod('disableScreenProtection');
      }

      _isEnabled = false;
      _preventScreenshot = false;
      _preventRecording = false;
      debugPrint('[ScreenSecurity] Protection disabled');
    } catch (e) {
      debugPrint('[ScreenSecurity] Failed to disable: $e');
    }
  }

  /// Check if screen is being recorded (iOS/macOS only)
  Future<bool> isScreenBeingRecorded() async {
    if (kIsWeb) return false;

    try {
      if (PlatformHelper.isIOS || PlatformHelper.isMacOS) {
        final result =
            await _channel.invokeMethod<bool>('isScreenBeingCaptured');
        return result ?? false;
      }
    } catch (e) {
      debugPrint('[ScreenSecurity] Recording check error: $e');
    }

    return false;
  }
}

/// Widget that protects its content from screenshots
class SecureContent extends StatefulWidget {
  /// The content to protect
  final Widget child;

  /// Widget to show when screen recording is detected
  final Widget? onRecordingWidget;

  /// Whether to prevent screenshots
  final bool preventScreenshot;

  /// Whether to prevent recording
  final bool preventRecording;

  /// Creates a secure content widget
  const SecureContent({
    super.key,
    required this.child,
    this.onRecordingWidget,
    this.preventScreenshot = true,
    this.preventRecording = true,
  });

  @override
  State<SecureContent> createState() => _SecureContentState();
}

class _SecureContentState extends State<SecureContent>
    with WidgetsBindingObserver {
  bool _isRecording = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enableProtection();
    _checkRecording();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkRecording();
    }
  }

  void _enableProtection() {
    ScreenSecurity.instance.enableProtection(
      preventScreenshot: widget.preventScreenshot,
      preventRecording: widget.preventRecording,
    );
  }

  Future<void> _checkRecording() async {
    final isRecording = await ScreenSecurity.instance.isScreenBeingRecorded();
    if (mounted && isRecording != _isRecording) {
      setState(() => _isRecording = isRecording);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isRecording && widget.onRecordingWidget != null) {
      return widget.onRecordingWidget!;
    }
    return widget.child;
  }
}

/// Default widget shown when screen recording is detected
class RecordingDetectedWidget extends StatelessWidget {
  /// Creates a recording detected widget
  const RecordingDetectedWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.videocam_off, size: 64, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Screen Recording Detected',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Content is hidden for security.',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
