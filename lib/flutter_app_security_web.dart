import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

/// Web implementation of FlutterAppSecurity plugin
class FlutterAppSecurityWeb {
  static void registerWith(Registrar registrar) {
    // Web platform is registered but security checks return safe defaults
    debugPrint(
        '[FlutterAppSecurityWeb] Registered - web security checks are limited');
  }

  /// Check if running in a development environment
  static bool isDevEnvironment() {
    try {
      final location = web.window.location;
      return location.hostname == 'localhost' ||
          location.hostname == '127.0.0.1' ||
          location.protocol == 'file:';
    } catch (_) {
      return false;
    }
  }

  /// Check if DevTools is open (basic detection)
  static bool isDevToolsOpen() {
    try {
      const threshold = 160;
      final widthThreshold =
          web.window.outerWidth - web.window.innerWidth > threshold;
      final heightThreshold =
          web.window.outerHeight - web.window.innerHeight > threshold;
      return widthThreshold || heightThreshold;
    } catch (_) {
      return false;
    }
  }

  /// Get basic browser info for security context
  static Map<String, dynamic> getBrowserInfo() {
    try {
      return {
        'userAgent': web.window.navigator.userAgent,
        'platform': web.window.navigator.platform,
        'language': web.window.navigator.language,
        'cookiesEnabled': web.window.navigator.cookieEnabled,
        'isSecureContext': web.window.isSecureContext,
        'protocol': web.window.location.protocol,
      };
    } catch (_) {
      return {};
    }
  }

  /// Check if running in secure context (HTTPS)
  static bool isSecureContext() {
    try {
      return web.window.isSecureContext;
    } catch (_) {
      return false;
    }
  }
}
