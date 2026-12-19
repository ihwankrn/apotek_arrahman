import 'package:flutter_test/flutter_test.dart';

import 'package:apotek_desktop/core/networking/api_config.dart';

void main() {
  group('ApiConfig', () {
    test('normalizes the base URL and keeps the backend API prefix', () {
      final config = ApiConfig(
        baseUrl: 'http://127.0.0.1:3000/api/v1/',
      );

      expect(config.baseUrl, 'http://127.0.0.1:3000/api/v1');
      expect(config.connectionTimeout, const Duration(seconds: 5));
      expect(config.receiveTimeout, const Duration(seconds: 15));
    });

    test('uses the Windows desktop development URL by default', () {
      expect(
        ApiConfig.fromEnvironment().baseUrl,
        ApiConfig.developmentBaseUrl,
      );
    });

    test('rejects invalid URLs and non-positive timeouts', () {
      expect(
        () => ApiConfig(baseUrl: 'localhost:3000'),
        throwsArgumentError,
      );
      expect(
        () => ApiConfig(
          baseUrl: ApiConfig.developmentBaseUrl,
          receiveTimeout: Duration.zero,
        ),
        throwsArgumentError,
      );
    });
  });
}
