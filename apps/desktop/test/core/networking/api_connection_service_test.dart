import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_connection_service.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';

void main() {
  test('checks the existing backend health ping endpoint', () async {
    late Uri requestedUri;
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'app': 'Apotek Arrahmanfarma API',
            'timestamp': '2026-11-29T06:00:00.000Z',
            'uptime': 120,
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    final connected = await ApiConnectionService(api).check();

    expect(connected, isTrue);
    expect(requestedUri.path, '/api/v1/health/ping');
  });

  test('rejects an unexpected health response shape', () async {
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(jsonEncode({'status': 'unknown'}), 200),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      ApiConnectionService(api).check(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.invalidResponse,
        ),
      ),
    );
  });
}
