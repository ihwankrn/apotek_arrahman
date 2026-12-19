import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../models/stock_movement.dart';

class StockRepository {
  const StockRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<StockMovement> stockIn({
    required String productId,
    required int quantity,
    String? reason,
    String? reference,
  }) async {
    final response = await _apiClient.post(
      '/stock/in',
      body: _buildDeltaPayload(
        productId: productId,
        quantity: quantity,
        reason: reason,
        reference: reference,
      ),
    );
    return _parseMovement(response, 'Respons stok masuk tidak valid.');
  }

  Future<StockMovement> stockOut({
    required String productId,
    required int quantity,
    String? reason,
    String? reference,
  }) async {
    final response = await _apiClient.post(
      '/stock/out',
      body: _buildDeltaPayload(
        productId: productId,
        quantity: quantity,
        reason: reason,
        reference: reference,
      ),
    );
    return _parseMovement(response, 'Respons stok keluar tidak valid.');
  }

  Future<StockAdjustmentResult> adjust({
    required String productId,
    required int actualStock,
    String? reason,
    String? reference,
  }) async {
    final trimmedReason = reason?.trim();
    final trimmedReference = reference?.trim();
    final response = await _apiClient.post(
      '/stock/adjustment',
      body: {
        'productId': productId,
        'actualStock': actualStock,
        if (trimmedReason != null && trimmedReason.isNotEmpty)
          'reason': trimmedReason,
        if (trimmedReference != null && trimmedReference.isNotEmpty)
          'reference': trimmedReference,
      },
    );
    try {
      return StockAdjustmentResult.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons penyesuaian stok tidak valid.',
        cause: error,
      );
    }
  }

  Future<StockMovementPage> fetchMovements({
    required int page,
    required int limit,
    String? productId,
    StockMovementType? type,
    String? search,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _apiClient.get(
      '/stock/movements',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (productId != null && productId.isNotEmpty) 'productId': productId,
        if (type != null) 'type': type.apiValue,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
      },
    );
    return _parsePage(response);
  }

  Future<StockMovementPage> fetchProductMovements({
    required String productId,
    required int page,
    required int limit,
    StockMovementType? type,
  }) async {
    final response = await _apiClient.get(
      '/stock/products/$productId/movements',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (type != null) 'type': type.apiValue,
      },
    );
    return _parsePage(response);
  }

  Map<String, Object?> _buildDeltaPayload({
    required String productId,
    required int quantity,
    String? reason,
    String? reference,
  }) {
    final trimmedReason = reason?.trim();
    final trimmedReference = reference?.trim();
    return {
      'productId': productId,
      'quantity': quantity,
      if (trimmedReason != null && trimmedReason.isNotEmpty)
        'reason': trimmedReason,
      if (trimmedReference != null && trimmedReference.isNotEmpty)
        'reference': trimmedReference,
    };
  }

  StockMovement _parseMovement(Object? response, String errorMessage) {
    try {
      return StockMovement.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: errorMessage,
        cause: error,
      );
    }
  }

  StockMovementPage _parsePage(Object? response) {
    try {
      return StockMovementPage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data riwayat mutasi stok dari server tidak valid.',
        cause: error,
      );
    }
  }
}
