import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';

// Conditional imports for platform-specific functionality
import 'ssl_pinning_io.dart' if (dart.library.html) 'ssl_pinning_stub.dart'
    as impl;

/// SSL Certificate Pinning
class SslPinning {
  static SslPinning? _instance;

  /// Get the singleton instance
  static SslPinning get instance => _instance ??= SslPinning._();

  SslPinning._();

  List<String> _certificatePins = [];
  bool _isInitialized = false;

  /// Whether SSL pinning is enabled
  bool get isEnabled => _isInitialized && _certificatePins.isNotEmpty;

  /// Current certificate pins
  List<String> get certificatePins => List.unmodifiable(_certificatePins);

  /// Initialize with certificate pins
  Future<void> initialize({required List<String> certificatePins}) async {
    _certificatePins = List.from(certificatePins);
    _isInitialized = true;
    debugPrint('[SslPinning] Initialized with ${certificatePins.length} pins');
  }

  /// Get a configured HttpClient with SSL pinning (mobile/desktop only)
  /// Returns null on web platform
  Object? getSecureHttpClient() {
    if (kIsWeb) {
      debugPrint('[SslPinning] HttpClient not available on web');
      return null;
    }

    final client = impl.createHttpClient();

    if (_certificatePins.isEmpty) {
      debugPrint('[SslPinning] Warning: No pins configured');
    }

    return client;
  }

  /// Verify a certificate pin against pinned certificates
  bool verifyCertificatePin(String pin) {
    if (_certificatePins.isEmpty) {
      debugPrint('[SslPinning] No pins configured, skipping');
      return true;
    }

    final isValid = _certificatePins.contains(pin);

    if (!isValid) {
      debugPrint('[SslPinning] Pin mismatch!');
      debugPrint('[SslPinning] Expected one of: $_certificatePins');
      debugPrint('[SslPinning] Got: $pin');
    }

    return isValid;
  }

  /// Add a certificate pin at runtime
  void addPin(String pin) {
    if (!_certificatePins.contains(pin)) {
      _certificatePins.add(pin);
    }
  }

  /// Remove a certificate pin
  void removePin(String pin) {
    _certificatePins.remove(pin);
  }

  /// Clear all pins
  void clearPins() {
    _certificatePins.clear();
  }
}

/// Helper to generate certificate pins
class CertificatePinGenerator {
  /// Generate pin from PEM certificate string
  static String? fromPem(String pemCertificate) {
    try {
      final lines = pemCertificate.split('\n');
      final base64Lines = lines.where((line) =>
          !line.startsWith('-----BEGIN') && !line.startsWith('-----END'));
      final base64String = base64Lines.join('');
      final bytes = base64.decode(base64String);
      final hash = sha256.convert(bytes);
      return base64.encode(hash.bytes);
    } catch (e) {
      debugPrint('[CertificatePinGenerator] Error: $e');
      return null;
    }
  }

  /// Generate pin from DER bytes
  static String fromBytes(List<int> derBytes) {
    final hash = sha256.convert(derBytes);
    return base64.encode(hash.bytes);
  }

  /// Generate pin from file (mobile/desktop only)
  static Future<String?> fromFile(String filePath) async {
    if (kIsWeb) {
      debugPrint('[CertificatePinGenerator] File access not available on web');
      return null;
    }

    try {
      final bytes = await impl.readCertificateFile(filePath);
      if (bytes == null) return null;
      return fromBytes(bytes);
    } catch (e) {
      debugPrint('[CertificatePinGenerator] Error: $e');
      return null;
    }
  }
}
