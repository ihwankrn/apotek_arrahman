import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/auth/data/auth_session_store.dart';
import 'package:apotek_desktop/features/auth/models/authenticated_user.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final config = ApiConfig(
    baseUrl: 'http://localhost:3000/api/v1',
  );

  test('decodes successful JSON and builds a prefixed request with headers',
      () async {
    late http.Request capturedRequest;
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({'data': 'ok'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(api.close);

    final result = await api.get(
      '/categories',
      queryParameters: {'page': '2', 'search': 'vitamin c'},
      accessToken: 'test-token',
    );

    expect(result, {'data': 'ok'});
    expect(capturedRequest.url.path, '/api/v1/categories');
    expect(capturedRequest.url.queryParameters, {
      'page': '2',
      'search': 'vitamin c',
    });
    expect(
      capturedRequest.headers.entries
          .singleWhere((entry) => entry.key.toLowerCase() == 'authorization')
          .value,
      'Bearer test-token',
    );
    expect(
      capturedRequest.headers.entries
          .singleWhere((entry) => entry.key.toLowerCase() == 'accept')
          .value,
      'application/json',
    );
  });

  test('sends JSON bodies for POST, PUT, PATCH, and DELETE', () async {
    final requests = <http.Request>[];
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('', 204);
      }),
    );
    addTearDown(api.close);
    const body = {'name': 'Vitamin C'};

    await api.post('/categories', body: body);
    await api.put('/categories/1', body: body);
    await api.patch('/categories/1', body: body);
    await api.delete('/categories/1', body: body);

    expect(
      requests.map((request) => request.method),
      ['POST', 'PUT', 'PATCH', 'DELETE'],
    );
    for (final request in requests) {
      expect(jsonDecode(request.body), body);
      expect(
        request.headers.entries
            .singleWhere((entry) => entry.key.toLowerCase() == 'content-type')
            .value,
        'application/json',
      );
    }
  });

  group('HTTP error mapping', () {
    const cases = <int, ApiExceptionKind>{
      400: ApiExceptionKind.badRequest,
      401: ApiExceptionKind.unauthorized,
      403: ApiExceptionKind.forbidden,
      404: ApiExceptionKind.notFound,
      500: ApiExceptionKind.server,
    };

    for (final entry in cases.entries) {
      test('maps HTTP ${entry.key}', () async {
        final api = ApiClient(
          config: config,
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'statusCode': entry.key,
                'message': 'Backend detail',
              }),
              entry.key,
            ),
          ),
        );
        addTearDown(api.close);

        await expectLater(
          api.get('/categories'),
          throwsA(
            isA<ApiException>()
                .having((error) => error.kind, 'kind', entry.value)
                .having((error) => error.statusCode, 'statusCode', entry.key),
          ),
        );
      });
    }

    test('preserves NestJS validation messages for HTTP 400', () async {
      final api = ApiClient(
        config: config,
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'statusCode': 400,
              'message': ['name should not be empty', 'name must be a string'],
              'error': 'Bad Request',
            }),
            400,
          ),
        ),
      );
      addTearDown(api.close);

      await expectLater(
        api.get('/categories'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.message,
            'message',
            contains('name should not be empty'),
          ),
        ),
      );
    });
  });

  test('maps invalid successful JSON responses', () async {
    final api = ApiClient(
      config: config,
      client: MockClient(
        (_) async => http.Response('not-json', 200),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      api.get('/health/ping'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.invalidResponse,
        ),
      ),
    );
  });

  test('maps connection failures and timeouts', () async {
    final connectionApi = ApiClient(
      config: config,
      client: MockClient(
        (request) async =>
            throw http.ClientException('Connection refused', request.url),
      ),
    );
    addTearDown(connectionApi.close);

    await expectLater(
      connectionApi.get('/health/ping'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          kIsWeb
              ? ApiExceptionKind.corsOrConnection
              : ApiExceptionKind.connection,
        ),
      ),
    );

    final completer = Completer<http.Response>();
    final timeoutApi = ApiClient(
      config: ApiConfig(
        baseUrl: ApiConfig.developmentBaseUrl,
        receiveTimeout: const Duration(milliseconds: 10),
      ),
      client: MockClient((_) => completer.future),
    );
    addTearDown(timeoutApi.close);

    await expectLater(
      timeoutApi.get('/health/ping'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.timeout,
        ),
      ),
    );
  });

  test('automatically attaches a saved token and clears it on HTTP 401',
      () async {
    SharedPreferences.setMockInitialValues({});
    final store = AuthSessionStore();
    await store.saveSession(
      accessToken: 'stored-jwt',
      user: const AuthenticatedUser(
        id: 'user-1',
        username: 'owner',
        fullName: 'Owner Apotek',
        role: 'OWNER',
        permissions: [],
      ),
    );
    late http.Request capturedRequest;
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
            '{"statusCode":401,"message":"Unauthorized"}', 401);
      }),
      accessTokenProvider: () async => store.accessToken,
      onUnauthorized: store.clear,
    );
    addTearDown(api.close);

    await expectLater(
      api.get('/products'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.unauthorized,
        ),
      ),
    );

    expect(
      capturedRequest.headers.entries
          .singleWhere((entry) => entry.key.toLowerCase() == 'authorization')
          .value,
      'Bearer stored-jwt',
    );
    expect(store.isAuthenticated, isFalse);
  });
}
