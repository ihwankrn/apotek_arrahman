import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/user_account.dart';

class UsersRepository {
  const UsersRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PaginatedUsers> fetchUsers({
    int page = 1,
    int limit = 15,
    String? search,
    String? role,
    bool? isActive,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
      if (isActive != null) 'isActive': isActive.toString(),
    };
    final response = await _apiClient.get('/users', queryParameters: query);
    try {
      return PaginatedUsers.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data pengguna dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<UserAccount> createUser({
    required String username,
    required String password,
    required String fullName,
    required String role,
  }) async {
    final response = await _apiClient.post(
      '/users',
      body: {
        'username': username.trim(),
        'password': password,
        'fullName': fullName.trim(),
        'role': role,
      },
    );
    return _parseUser(response, 'Respons pembuatan pengguna tidak valid.');
  }

  Future<UserAccount> updateUser({
    required String id,
    required String fullName,
    required String role,
  }) async {
    final response = await _apiClient.patch(
      '/users/$id',
      body: {
        'fullName': fullName.trim(),
        'role': role,
      },
    );
    return _parseUser(response, 'Respons perubahan pengguna tidak valid.');
  }

  Future<UserAccount> updateUserStatus({
    required String id,
    required bool isActive,
  }) async {
    final response = await _apiClient.patch(
      '/users/$id/status',
      body: {'isActive': isActive},
    );
    return _parseUser(response, 'Respons perubahan status pengguna tidak valid.');
  }

  Future<void> resetPassword({
    required String id,
    required String newPassword,
  }) async {
    await _apiClient.post(
      '/users/$id/reset-password',
      body: {'newPassword': newPassword},
    );
  }

  UserAccount _parseUser(Object? response, String message) {
    try {
      return UserAccount.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: message,
        cause: error,
      );
    }
  }
}
