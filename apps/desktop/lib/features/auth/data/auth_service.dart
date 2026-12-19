import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import 'auth_session_store.dart';
import '../models/authenticated_user.dart';

class AuthService {
  const AuthService({
    required ApiClient apiClient,
    required AuthSessionStore sessionStore,
  })  : _apiClient = apiClient,
        _sessionStore = sessionStore;

  final ApiClient _apiClient;
  final AuthSessionStore _sessionStore;

  Future<AuthenticatedUser> login({
    required String username,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/auth/login',
      body: {
        'username': username,
        'password': password,
      },
      requiresAuth: false,
    );

    if (response is! Map<String, dynamic>) {
      throw const ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons login dari server tidak valid.',
      );
    }

    final accessToken = response['accessToken'];
    if (accessToken is! String || accessToken.isEmpty) {
      throw const ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons login tidak berisi token akses yang valid.',
      );
    }

    late final AuthenticatedUser user;
    try {
      user = AuthenticatedUser.fromJson(response['user']);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data pengguna dari server tidak valid.',
        cause: error,
      );
    }

    await _sessionStore.saveSession(
      accessToken: accessToken,
      user: user,
    );
    return user;
  }

  Future<void> restoreSession() => _sessionStore.restore();

  Future<void> logout() async {
    final accessToken = _sessionStore.accessToken;
    try {
      if (accessToken != null) {
        await _apiClient.post(
          '/auth/logout',
          accessToken: accessToken,
          requiresAuth: false,
        );
      }
    } finally {
      await _sessionStore.clear();
    }
  }
}
