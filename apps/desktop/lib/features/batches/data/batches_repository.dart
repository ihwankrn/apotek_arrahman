import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../../products/data/product_repository.dart';
import '../../products/models/product.dart';
import '../models/product_batch.dart';

class BatchesRepository {
  const BatchesRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PaginatedBatches> fetchBatches({
    int page = 1,
    int limit = 15,
    String? search,
    String? status,
    int daysAhead = 30,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      'daysAhead': '$daysAhead',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
    };
    final response = await _apiClient.get('/batches', queryParameters: query);
    try {
      return PaginatedBatches.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data batch dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<BatchAlertsSummary> fetchSummary({int daysAhead = 30}) async {
    final response = await _apiClient.get(
      '/batches/alerts/summary',
      queryParameters: {'daysAhead': '$daysAhead'},
    );
    try {
      return BatchAlertsSummary.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Ringkasan peringatan kedaluwarsa tidak valid.',
        cause: error,
      );
    }
  }

  Future<List<Product>> fetchActiveProducts({String? search}) async {
    final page = await ProductRepository(_apiClient).fetch(
      page: 1,
      limit: 50,
      search: search,
      isActive: true,
    );
    return List.unmodifiable(page.items);
  }

  Future<ProductBatchItem> createBatch({
    required String productId,
    required String batchNumber,
    required DateTime expiryDate,
    required int initialQuantity,
    double? purchasePrice,
    String? notes,
  }) async {
    final response = await _apiClient.post(
      '/batches',
      body: {
        'productId': productId,
        'batchNumber': batchNumber.trim(),
        'expiryDate': expiryDate.toUtc().toIso8601String(),
        'initialQuantity': initialQuantity,
        if (purchasePrice != null) 'purchasePrice': purchasePrice,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    try {
      return ProductBatchItem.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons pembuatan batch tidak valid.',
        cause: error,
      );
    }
  }

  Future<ProductBatchItem> updateBatch({
    required String id,
    DateTime? expiryDate,
    int? remainingQuantity,
    String? notes,
    bool? isActive,
  }) async {
    final response = await _apiClient.patch(
      '/batches/$id',
      body: {
        if (expiryDate != null)
          'expiryDate': expiryDate.toUtc().toIso8601String(),
        if (remainingQuantity != null) 'remainingQuantity': remainingQuantity,
        if (notes != null) 'notes': notes.trim(),
        if (isActive != null) 'isActive': isActive,
      },
    );
    try {
      return ProductBatchItem.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons perubahan batch tidak valid.',
        cause: error,
      );
    }
  }
}
