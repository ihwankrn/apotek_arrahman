import 'dart:convert';

import 'package:apotek_owner_mobile/core/network/api_client.dart';
import 'package:apotek_owner_mobile/core/storage/owner_session_store.dart';
import 'package:apotek_owner_mobile/features/auth/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('OWNER login stores token and user in session store', () async {
    final sessions = _MemorySessionStore();
    final client = _FakeHttpClient((request) async {
      expect(request.url.path, '/api/v1/auth/login');
      expect(jsonDecode(request.body), {
        'username': 'owner',
        'password': 'secret',
      });
      return http.Response(
        jsonEncode({
          'accessToken': 'owner-token',
          'user': {
            'id': 'owner-1',
            'username': 'owner',
            'fullName': 'Owner',
            'role': 'OWNER',
          },
        }),
        200,
      );
    });
    final api = ApiClient(
      baseUrl: 'http://localhost:3000/api/v1',
      accessTokenProvider: () async => null,
      client: client,
    );
    final repository = AuthRepository(api: api, sessions: sessions);

    final user = await repository.login('owner', 'secret');

    expect(user.isOwner, isTrue);
    expect(sessions.session?.accessToken, 'owner-token');
    expect(sessions.session?.user.username, 'owner');
  });

  test('non-OWNER login is rejected without storing its token', () async {
    final sessions = _MemorySessionStore();
    final client = _FakeHttpClient((_) async => http.Response(
          jsonEncode({
            'accessToken': 'employee-token',
            'user': {
              'id': 'employee-1',
              'username': 'employee',
              'fullName': 'Employee',
              'role': 'PEGAWAI',
            },
          }),
          200,
        ));
    final repository = AuthRepository(
      api: ApiClient(
        baseUrl: 'http://localhost:3000/api/v1',
        accessTokenProvider: () async => null,
        client: client,
      ),
      sessions: sessions,
    );

    await expectLater(
      repository.login('employee', 'secret'),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 403),
      ),
    );
    expect(sessions.session, isNull);
  });

  test('401 response notifies session handler and preserves HTTP status',
      () async {
    var expired = false;
    final api = ApiClient(
      baseUrl: 'http://localhost:3000/api/v1',
      accessTokenProvider: () async => 'expired-token',
      client: _FakeHttpClient((_) async => http.Response(
            jsonEncode({'message': 'Unauthorized'}),
            401,
          )),
      onUnauthorized: () async => expired = true,
    );

    await expectLater(
      api.get('/products'),
      throwsA(isA<ApiException>()
          .having((error) => error.isUnauthorized, '401', true)),
    );
    expect(expired, isTrue);
  });
}

class _MemorySessionStore implements OwnerSessionStore {
  OwnerSession? session;

  @override
  Future<void> clear() async => session = null;

  @override
  Future<OwnerSession?> read() async => session;

  @override
  Future<void> write(OwnerSession value) async => session = value;
}

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.Response> Function(http.Request request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request as http.Request);
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}
