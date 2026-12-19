import 'dart:async';
import 'package:apotek_owner_mobile/core/network/api_client.dart';
import 'package:apotek_owner_mobile/core/storage/owner_session_store.dart';
import 'package:apotek_owner_mobile/features/auth/data/auth_repository.dart';
import 'package:apotek_owner_mobile/features/auth/models/owner_user.dart';
import 'package:apotek_owner_mobile/features/auth/presentation/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('restores a saved OWNER session', () async {
    final gateway = _FakeGateway()
      ..session = const OwnerSession(
        accessToken: 'saved-token',
        user: _owner,
      );
    final controller = OwnerAuthController(gateway);

    await controller.initialize();

    expect(controller.status, OwnerAuthStatus.signedIn);
    expect(controller.user?.role, 'OWNER');
    expect(gateway.cleared, isFalse);
  });

  test('clears a saved non-OWNER session on restore', () async {
    final gateway = _FakeGateway()
      ..session = const OwnerSession(
        accessToken: 'employee-token',
        user: OwnerUser(
          id: 'employee-id',
          username: 'cashier',
          fullName: 'Cashier',
          role: 'PEGAWAI',
        ),
      );
    final controller = OwnerAuthController(gateway);

    await controller.initialize();

    expect(controller.status, OwnerAuthStatus.signedOut);
    expect(gateway.cleared, isTrue);
  });

  test('reports loading and then shows network error', () async {
    final client = _FailingHttpClient();
    final repository = AuthRepository(
      api: ApiClient(
        baseUrl: 'http://localhost:3000/api/v1',
        accessTokenProvider: () async => null,
        client: client,
      ),
      sessions: _MemorySessionStore(),
    );
    final controller = OwnerAuthController(repository);
    final pending = controller.login('owner', 'secret');

    expect(controller.isSubmitting, isTrue);
    client.complete();
    expect(await pending, isFalse);
    expect(controller.isSubmitting, isFalse);
    expect(
      controller.errorMessage,
      'Server tidak dapat dihubungi. Periksa jaringan dan alamat API.',
    );
    expect(controller.status, OwnerAuthStatus.signedOut);
  });

  test('expired token clears local session and requires login', () async {
    final gateway = _FakeGateway()
      ..session = const OwnerSession(accessToken: 'expired', user: _owner);
    final controller = OwnerAuthController(gateway);
    await controller.initialize();

    await controller.expireSession();

    expect(gateway.cleared, isTrue);
    expect(controller.status, OwnerAuthStatus.signedOut);
    expect(controller.user, isNull);
    expect(
      controller.errorMessage,
      'Sesi telah berakhir. Silakan masuk kembali.',
    );
  });
}

const _owner = OwnerUser(
  id: 'owner-id',
  username: 'owner',
  fullName: 'Owner',
  role: 'OWNER',
);

class _FakeGateway implements OwnerAuthGateway {
  OwnerSession? session;
  bool cleared = false;

  @override
  Future<void> clearLocalSession() async {
    session = null;
    cleared = true;
  }

  @override
  Future<OwnerUser> login(String username, String password) async => _owner;

  @override
  Future<void> logout() async => clearLocalSession();

  @override
  Future<OwnerSession?> restoreSession() async => session;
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

class _FailingHttpClient extends http.BaseClient {
  final _pending = Completer<void>();

  void complete() => _pending.complete();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await _pending.future;
    throw http.ClientException('Network unavailable');
  }
}
