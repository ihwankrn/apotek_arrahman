import 'api_client.dart';
import 'api_exception.dart';

class ApiConnectionService {
  const ApiConnectionService(this._client);

  final ApiClient _client;

  Future<bool> check() async {
    final response = await _client.get('/health/ping', requiresAuth: false);
    if (response is Map && response['status'] == 'ok') return true;

    throw const ApiException(
      kind: ApiExceptionKind.invalidResponse,
      message:
          'Backend merespons dengan format health check yang tidak dikenal.',
    );
  }
}
