# Contributing to Flutter App Security

Thank you for your interest in contributing to Flutter App Security! This document provides guidelines and instructions for contributing.

## Code of Conduct

Please be respectful and constructive in all interactions. We're all here to make this package better.

## How to Contribute

### Reporting Bugs

1. Check if the bug has already been reported in [Issues](https://github.com/YOUR_USERNAME/flutter_app_security/issues)
2. If not, create a new issue with:
   - Clear title describing the bug
   - Steps to reproduce
   - Expected vs actual behavior
   - Flutter version (`flutter --version`)
   - Platform (Android/iOS/macOS/Windows/Web)
   - Device/emulator information

### Suggesting Features

1. Check existing issues for similar feature requests
2. Create a new issue with:
   - Clear description of the feature
   - Use case / why it's needed
   - Proposed implementation (optional)

### Pull Requests

1. **Fork** the repository
2. **Create a branch** from `main`:
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Make your changes**
4. **Test your changes**:
   ```bash
   flutter test
   flutter analyze
   ```
5. **Format your code**:
   ```bash
   dart format lib/ test/
   ```
6. **Commit with a clear message**:
   ```bash
   git commit -m "Add: description of feature"
   # or
   git commit -m "Fix: description of bug fix"
   ```
7. **Push** to your fork:
   ```bash
   git push origin feature/your-feature-name
   ```
8. **Create a Pull Request** to the `main` branch

## Development Setup

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/flutter_app_security.git
cd flutter_app_security

# Get dependencies
flutter pub get

# Run tests
flutter test

# Run analyzer
flutter analyze

# Run example app
cd example
flutter run
```

## Code Style Guidelines

### Dart Style

- Follow [Effective Dart](https://dart.dev/guides/language/effective-dart)
- Use `dart format` before committing
- Maximum line length: 80 characters

### Documentation

- Document all public APIs with `///` doc comments
- Include examples in doc comments where helpful
- Update README.md for significant changes

### Commit Messages

Use clear, descriptive commit messages:

```
Add: new feature description
Fix: bug description
Update: what was updated
Refactor: what was refactored
Docs: documentation changes
Test: test changes
```

## Architecture

### File Structure

```
lib/
├── flutter_app_security.dart      # Main export
├── flutter_app_security_web.dart  # Web plugin
└── src/
    ├── app_security.dart          # Main service
    ├── security_config.dart       # Configuration
    ├── security_result.dart       # Result types
    ├── platform_helper.dart       # Platform detection
    └── checks/
        ├── root_detection.dart    # + _io.dart + _stub.dart
        ├── emulator_detection.dart
        ├── debug_detection.dart
        ├── tampering_detection.dart
        ├── ssl_pinning.dart
        └── screen_security.dart
```

### Cross-Platform Pattern

When adding platform-specific code:

1. Create the main file with conditional import:
   ```dart
   import 'feature_io.dart' if (dart.library.html) 'feature_stub.dart' as impl;
   ```

2. Create `feature_io.dart` with dart:io implementation

3. Create `feature_stub.dart` with web-safe stubs

4. Use `PlatformHelper` for platform detection (not dart:io Platform)

## Testing

- Write tests for new features
- Maintain existing test coverage
- Test on multiple platforms when possible

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test file
flutter test test/specific_test.dart
```

## Review Process

1. All PRs require at least one review
2. CI must pass (analyze, test, build)
3. No merge conflicts with main
4. Documentation updated if needed

## Questions?

Open an issue with the "question" label or start a discussion.

Thank you for contributing!
