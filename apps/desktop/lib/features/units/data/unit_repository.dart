import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/unit.dart';

class UnitRepository {
  const UnitRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<UnitPage> fetch({
    required int page,
    required int limit,
    String? search,
  }) async {
    final response = await _apiClient.get(
      '/units',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    try {
      return UnitPage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data satuan dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Unit> create({
    required String name,
    required String symbol,
  }) async {
    final response = await _apiClient.post(
      '/units',
      body: {
        'name': name,
        'symbol': symbol,
      },
    );
    return _parseUnit(response, 'Respons satuan baru tidak valid.');
  }

  Future<Unit> update({
    required int id,
    required String name,
    required String symbol,
    required bool isActive,
  }) async {
    final response = await _apiClient.patch(
      '/units/$id',
      body: {
        'name': name,
        'symbol': symbol,
        'isActive': isActive,
      },
    );
    return _parseUnit(response, 'Respons pembaruan satuan tidak valid.');
  }

  Future<Unit> deactivate(int id) async {
    final response = await _apiClient.delete('/units/$id');
    return _parseUnit(response, 'Respons penonaktifan satuan tidak valid.');
  }

  Unit _parseUnit(Object? response, String message) {
    try {
      return Unit.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: message,
        cause: error,
      );
    }
  }
}
