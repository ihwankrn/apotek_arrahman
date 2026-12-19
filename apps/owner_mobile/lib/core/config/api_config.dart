import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const _configuredBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  static String get baseUrl {
    final uri = Uri.tryParse(_configuredBaseUrl);
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw StateError(
          'API_BASE_URL harus berupa URL HTTP atau HTTPS yang valid.');
    }
    if (kReleaseMode && uri.scheme != 'https') {
      throw StateError(
          'Build release Owner Mobile hanya menerima API melalui HTTPS.');
    }
    return _configuredBaseUrl.replaceFirst(RegExp(r'/+$'), '');
  }
}
