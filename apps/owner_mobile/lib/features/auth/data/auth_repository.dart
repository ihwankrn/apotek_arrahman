import '../../../core/network/api_client.dart';
import '../../../core/storage/owner_session_store.dart';
import '../models/owner_user.dart';

abstract interface class OwnerAuthGateway {
  Future<OwnerSession?> restoreSession();
  Future<OwnerUser> login(String username, String password);
  Future<void> logout();
  Future<void> clearLocalSession();
}

class AuthRepository implements OwnerAuthGateway {
  AuthRepository({required ApiClient api, required OwnerSessionStore sessions})
      : _api = api,
        _sessions = sessions;

  final ApiClient _api;
  final OwnerSessionStore _sessions;

  @override
  Future<OwnerSession?> restoreSession() => _sessions.read();

  @override
  Future<OwnerUser> login(String username, String password) async {
    final payload = await _api.post(
      '/auth/login',
      authenticated: false,
      body: {'username': username, 'password': password},
    );
    if (payload is! Map<String, dynamic> ||
        payload['accessToken'] is! String ||
        payload['user'] is! Map<String, dynamic>) {
      throw const ApiException('Respons login dari server tidak lengkap.');
    }

    final user = OwnerUser.fromJson(payload['user'] as Map<String, dynamic>);
    if (!user.isOwner) {
      throw const ApiException(
        'Aplikasi Owner Mobile hanya dapat digunakan oleh akun OWNER.',
        statusCode: 403,
      );
    }
    final token = payload['accessToken'] as String;
    if (token.isEmpty) {
      throw const ApiException('Token login kosong dari server.');
    }

    await _sessions.write(OwnerSession(accessToken: token, user: user));
    return user;
  }

  @override
  Future<void> logout() async {
    try {
      final session = await _sessions.read();
      if (session != null) {
        await _api.post('/auth/logout');
      }
    } finally {
      await _sessions.clear();
    }
  }

  @override
  Future<void> clearLocalSession() => _sessions.clear();
}
