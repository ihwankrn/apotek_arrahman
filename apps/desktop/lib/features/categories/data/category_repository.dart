import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/category.dart';

class CategoryRepository {
  const CategoryRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CategoryPage> fetch({
    required int page,
    required int limit,
    String? search,
  }) async {
    final response = await _apiClient.get(
      '/categories',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    try {
      return CategoryPage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data kategori dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Category> create({
    required String name,
    String? description,
  }) async {
    final response = await _apiClient.post(
      '/categories',
      body: {
        'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );
    try {
      return Category.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons kategori baru tidak valid.',
        cause: error,
      );
    }
  }

  Future<Category> update({
    required int id,
    required String name,
    String? description,
    required bool isActive,
  }) async {
    final response = await _apiClient.patch(
      '/categories/$id',
      body: {
        'name': name,
        'description': description,
        'isActive': isActive,
      },
    );
    try {
      return Category.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons pembaruan kategori tidak valid.',
        cause: error,
      );
    }
  }

  Future<Category> deactivate(int id) async {
    final response = await _apiClient.delete('/categories/$id');
    try {
      return Category.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons penonaktifan kategori tidak valid.',
        cause: error,
      );
    }
  }
}
