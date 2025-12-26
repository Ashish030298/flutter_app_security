import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_app_security/flutter_app_security.dart';

void main() {
  group('SecurityConfig', () {
    test('default config has expected values', () {
      const config = SecurityConfig();
      expect(config.checkRootJailbreak, isTrue);
      expect(config.checkEmulator, isTrue);
      expect(config.checkDebugMode, isTrue);
      expect(config.checkTampering, isTrue);
    });

    test('development config has all checks disabled', () {
      final config = SecurityConfig.development();
      expect(config.checkRootJailbreak, isFalse);
      expect(config.checkEmulator, isFalse);
      expect(config.checkDebugMode, isFalse);
      expect(config.checkTampering, isFalse);
    });

    test('config can be customized', () {
      const config = SecurityConfig(
        checkRootJailbreak: false,
        checkEmulator: true,
        checkDebugMode: false,
        checkTampering: true,
      );
      expect(config.checkRootJailbreak, isFalse);
      expect(config.checkEmulator, isTrue);
      expect(config.checkDebugMode, isFalse);
      expect(config.checkTampering, isTrue);
    });
  });

  group('CheckResult', () {
    test('pass result has passed = true', () {
      final result = CheckResult.pass();
      expect(result.passed, isTrue);
      expect(result.reason, isEmpty);
      expect(result.indicators, isEmpty);
    });

    test('fail result has passed = false', () {
      final result =
          CheckResult.fail('Test failure', indicators: ['indicator1']);
      expect(result.passed, isFalse);
      expect(result.reason, equals('Test failure'));
      expect(result.indicators, contains('indicator1'));
    });
  });

  group('SecurityCheckResult', () {
    test('secure result has isSecure = true', () {
      final result = SecurityCheckResult.secure();
      expect(result.isSecure, isTrue);
      expect(result.detectedThreats, isEmpty);
    });

    test('threat descriptions are available', () {
      final description =
          SecurityCheckResult.getThreatDescription(SecurityThreat.rootedDevice);
      expect(description, isNotEmpty);
    });
  });
}
