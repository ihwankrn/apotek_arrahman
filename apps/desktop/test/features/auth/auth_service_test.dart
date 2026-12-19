import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/auth/data/auth_service.dart';
import 'package:apotek_desktop/features/auth/data/auth_session_store.dart';
import 'package:apotek_desktop/features/auth/models/authenticated_user.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('login posts backend credentials and persists returned session',
      () async {
    final store = AuthSessionStore();
    late http.Request capturedRequest;
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'accessToken': 'jwt-value',
            'user': {
              'id': 'user-1',
              'username': 'owner',
              'fullName': 'Owner Apotek',
              'role': 'OWNER',
              'permissions': ['product:read'],
            },
          }),
          201,
        );
      }),
      accessTokenProvider: () async => 'previous-token',
    );
    addTearDown(api.close);
    final service = AuthService(apiClient: api, sessionStore: store);

    final user =
        await service.login(username: 'owner', password: 'password-value');
    final preferences = await SharedPreferences.getInstance();

    expect(
      capturedRequest.url,
      Uri.parse('http://localhost:3000/api/v1/auth/login'),
    );
    expect(capturedRequest.method, 'POST');
    expect(jsonDecode(capturedRequest.body), {
      'username': 'owner',
      'password': 'password-value',
    });
    expect(
      capturedRequest.headers.keys.any(
        (key) => key.toLowerCase() == 'authorization',
      ),
      isFalse,
    );
    expect(user.fullName, 'Owner Apotek');
    expect(user.role, 'OWNER');
    expect(store.accessToken, 'jwt-value');
    expect(preferences.getString(AuthSessionStore.accessTokenKey), 'jwt-value');
    expect(
      jsonDecode(preferences.getString(AuthSessionStore.userKey)!),
      user.toJson(),
    );
  });

  test('login failure does not persist a session', () async {
    final store = AuthSessionStore();
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          '{"statusCode":401,"message":"Unauthorized"}',
          401,
        ),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      AuthService(apiClient: api, sessionStore: store)
          .login(username: 'owner', password: 'wrong'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.unauthorized,
        ),
      ),
    );
    expect(store.accessToken, isNull);
    expect(store.user, isNull);
  });

  test('restores persisted session and logout clears server and local session',
      () async {
    final initialStore = AuthSessionStore();
    await initialStore.saveSession(
      accessToken: 'jwt-value',
      user: const AuthenticatedUser(
        id: 'user-1',
        username: 'owner',
        fullName: 'Owner Apotek',
        role: 'OWNER',
        permissions: ['product:read'],
      ),
    );

    final restoredStore = AuthSessionStore();
    await restoredStore.restore();
    expect(restoredStore.isAuthenticated, isTrue);
    expect(restoredStore.user?.fullName, 'Owner Apotek');

    late http.Request logoutRequest;
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient((request) async {
        logoutRequest = request;
        return http.Response('{"message":"Logout success"}', 201);
      }),
    );
    addTearDown(api.close);

    await AuthService(apiClient: api, sessionStore: restoredStore).logout();
    final preferences = await SharedPreferences.getInstance();

    expect(logoutRequest.url.path, '/api/v1/auth/logout');
    expect(
      logoutRequest.headers.entries
          .singleWhere((entry) => entry.key.toLowerCase() == 'authorization')
          .value,
      'Bearer jwt-value',
    );
    expect(restoredStore.isAuthenticated, isFalse);
    expect(preferences.getString(AuthSessionStore.accessTokenKey), isNull);
    expect(preferences.getString(AuthSessionStore.userKey), isNull);
  });

  test('clears malformed persisted user data on session restoration', () async {
    SharedPreferences.setMockInitialValues({
      AuthSessionStore.accessTokenKey: 'expired-or-invalid',
      AuthSessionStore.userKey: '{"unexpected":"shape"}',
    });
    final store = AuthSessionStore();

    await store.restore();

    expect(store.isRestored, isTrue);
    expect(store.isAuthenticated, isFalse);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(AuthSessionStore.accessTokenKey), isNull);
  });

  test('logout clears local session even when the backend request fails',
      () async {
    final store = AuthSessionStore();
    await store.saveSession(
      accessToken: 'jwt-value',
      user: const AuthenticatedUser(
        id: 'user-1',
        username: 'owner',
        fullName: 'Owner Apotek',
        role: 'OWNER',
        permissions: [],
      ),
    );
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          '{"statusCode":500,"message":"Unavailable"}',
          500,
        ),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      AuthService(apiClient: api, sessionStore: store).logout(),
      throwsA(isA<ApiException>()),
    );
    expect(store.isAuthenticated, isFalse);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(AuthSessionStore.accessTokenKey), isNull);
  });
}
