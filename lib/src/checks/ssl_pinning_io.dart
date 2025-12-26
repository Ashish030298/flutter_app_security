import 'dart:io';

/// Get a configured HttpClient (IO implementation)
HttpClient createHttpClient() {
  return HttpClient();
}

/// Generate pin from file (IO implementation)
Future<List<int>?> readCertificateFile(String filePath) async {
  try {
    final file = File(filePath);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

/// Check if file exists (IO implementation)
Future<bool> fileExists(String filePath) async {
  try {
    return await File(filePath).exists();
  } catch (_) {
    return false;
  }
}
