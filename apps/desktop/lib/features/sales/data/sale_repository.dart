import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../../products/data/product_repository.dart';
import '../../products/models/product.dart';
import '../models/sale.dart';

class SaleRepository {
  const SaleRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Sale> createSale({
    required PaymentMethod paymentMethod,
    required double paidAmount,
    String? customerName,
    String? notes,
    required List<Map<String, dynamic>> items,
  }) async {
    final trimmedCustomer = customerName?.trim();
    final trimmedNotes = notes?.trim();
    final response = await _apiClient.post(
      '/sales',
      body: {
        'paymentMethod': paymentMethod.apiValue,
        'paidAmount': paidAmount,
        if (trimmedCustomer != null && trimmedCustomer.isNotEmpty)
          'customerName': trimmedCustomer,
        if (trimmedNotes != null && trimmedNotes.isNotEmpty)
          'notes': trimmedNotes,
        'items': items,
      },
    );
    try {
      return Sale.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons transaksi penjualan dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<List<Product>> fetchActiveProducts({String? search}) async {
    final productRepo = ProductRepository(_apiClient);
    final page = await productRepo.fetch(
      page: 1,
      limit: 50,
      search: search,
      isActive: true,
    );
    return List.unmodifiable(page.items);
  }

  Future<SalePage> fetchSales({
    required int page,
    required int limit,
    PaymentMethod? paymentMethod,
    String? search,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final trimmedSearch = search?.trim();
    final response = await _apiClient.get(
      '/sales',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (paymentMethod != null) 'paymentMethod': paymentMethod.apiValue,
        if (trimmedSearch != null && trimmedSearch.isNotEmpty)
          'search': trimmedSearch,
        if (startDate != null) 'startDate': startDate.toUtc().toIso8601String(),
        if (endDate != null) 'endDate': endDate.toUtc().toIso8601String(),
      },
    );
    try {
      return SalePage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data riwayat penjualan dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Sale> fetchSaleById(String id) async {
    final response = await _apiClient.get('/sales/$id');
    try {
      return Sale.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Detail transaksi penjualan tidak valid.',
        cause: error,
      );
    }
  }

  Future<Sale> voidSale({required String id, String? reason}) async {
    final trimmedReason = reason?.trim();
    final response = await _apiClient.post(
      '/sales/$id/void',
      body: {
        if (trimmedReason != null && trimmedReason.isNotEmpty)
          'reason': trimmedReason,
      },
    );
    try {
      return Sale.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Respons pembatalan transaksi tidak valid.',
        cause: error,
      );
    }
  }

  Future<SalesReportSummary> fetchReportSummary({
    DateTime? startDate,
    DateTime? endDate,
    String groupBy = 'day',
  }) async {
    final response = await _apiClient.get(
      '/sales/reports/summary',
      queryParameters: {
        'groupBy': groupBy,
        if (startDate != null) 'startDate': startDate.toUtc().toIso8601String(),
        if (endDate != null) 'endDate': endDate.toUtc().toIso8601String(),
      },
    );
    try {
      return SalesReportSummary.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data laporan penjualan dari server tidak valid.',
        cause: error,
      );
    }
  }
}
