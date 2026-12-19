import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/supplier.dart';

class SupplierRepository {
  const SupplierRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<SupplierPage> fetch({
    required int page,
    required int limit,
    String? search,
  }) async {
    final response = await _apiClient.get(
      '/suppliers',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    try {
      return SupplierPage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data supplier dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Supplier> create({
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/suppliers',
      body: {
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'contactPerson': contactPerson,
        'notes': notes,
      },
    );
    return _parseSupplier(response, 'Respons supplier baru tidak valid.');
  }

  Future<Supplier> update({
    required int id,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
    String? notes,
    required bool isActive,
  }) async {
    final response = await _apiClient.patch(
      '/suppliers/$id',
      body: {
        'name': name,
        'phone': phone,
        'email': email,
        'address': address,
        'contactPerson': contactPerson,
        'notes': notes,
        'isActive': isActive,
      },
    );
    return _parseSupplier(response, 'Respons pembaruan supplier tidak valid.');
  }

  Future<Supplier> deactivate(int id) async {
    final response = await _apiClient.delete('/suppliers/$id');
    return _parseSupplier(
        response, 'Respons penonaktifan supplier tidak valid.');
  }

  Supplier _parseSupplier(Object? response, String message) {
    try {
      return Supplier.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: message,
        cause: error,
      );
    }
  }
}
