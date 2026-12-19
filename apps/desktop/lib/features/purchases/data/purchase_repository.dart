import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../../products/data/product_repository.dart';
import '../../products/models/product.dart';
import '../../suppliers/data/supplier_repository.dart';
import '../../suppliers/models/supplier.dart';
import '../models/purchase.dart';

class PurchaseRepository {
  const PurchaseRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PurchasePage> fetchPurchases({
    required int page,
    required int limit,
    PurchaseStatus? status,
    int? supplierId,
    String? search,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _apiClient.get(
      '/purchases',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (status != null) 'status': status.apiValue,
        if (supplierId != null) 'supplierId': '$supplierId',
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
      },
    );
    try {
      return PurchasePage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data riwayat pembelian dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Purchase> fetchPurchaseById(String id) async {
    final response = await _apiClient.get('/purchases/$id');
    try {
      return Purchase.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Detail pembelian dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Purchase> createPurchase({
    String? purchaseNumber,
    required int supplierId,
    String? notes,
    required List<Map<String, dynamic>> items,
  }) async {
    final trimmedNumber = purchaseNumber?.trim();
    final trimmedNotes = notes?.trim();
    final response = await _apiClient.post(
      '/purchases',
      body: {
        if (trimmedNumber != null && trimmedNumber.isNotEmpty)
          'purchaseNumber': trimmedNumber,
        'supplierId': supplierId,
        if (trimmedNotes != null && trimmedNotes.isNotEmpty)
          'notes': trimmedNotes,
        'items': items,
      },
    );
    try {
      return Purchase.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons pembuatan pembelian tidak valid.',
        cause: error,
      );
    }
  }

  Future<Purchase> receivePurchase(String id) async {
    final response = await _apiClient.post('/purchases/$id/receive');
    try {
      if (response is Map && response['purchase'] != null) {
        return Purchase.fromJson(response['purchase']);
      }
      return Purchase.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons penerimaan pembelian tidak valid.',
        cause: error,
      );
    }
  }

  Future<Purchase> cancelPurchase(String id) async {
    final response = await _apiClient.post('/purchases/$id/cancel');
    try {
      return Purchase.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons pembatalan pembelian tidak valid.',
        cause: error,
      );
    }
  }

  Future<List<Supplier>> fetchActiveSuppliers() async {
    final supplierRepo = SupplierRepository(_apiClient);
    final page = await supplierRepo.fetch(page: 1, limit: 100);
    return List.unmodifiable(page.items.where((s) => s.isActive));
  }

  Future<List<Product>> fetchActiveProducts({String? search}) async {
    final productRepo = ProductRepository(_apiClient);
    final page = await productRepo.fetch(
      page: 1,
      limit: 100,
      search: search,
      isActive: true,
    );
    return List.unmodifiable(page.items);
  }
}
