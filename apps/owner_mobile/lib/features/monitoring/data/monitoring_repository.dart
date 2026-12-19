import '../../../core/network/api_client.dart';
import '../models/monitoring_models.dart';

abstract interface class OwnerMonitoringGateway {
  Future<List<OwnerProduct>> products({String search = ''});
  Future<PagedSales> sales({int page = 1, int limit = 10, String search = ''});
  Future<OwnerSale> saleDetail(String id);
  Future<SalesReport> report(DateTime startDate, DateTime endDate);
  Future<OwnerDashboardData> dashboard(DateTime now);
}

class OwnerDashboardData {
  const OwnerDashboardData({
    required this.report,
    required this.lowStockProducts,
    required this.productCount,
    required this.latestSales,
  });

  final SalesReport report;
  final List<OwnerProduct> lowStockProducts;
  final int productCount;
  final List<OwnerSale> latestSales;
}

class MonitoringRepository implements OwnerMonitoringGateway {
  MonitoringRepository(this._api);

  final ApiClient _api;
  static const _pageLimit = 100;

  @override
  Future<List<OwnerProduct>> products({String search = ''}) async {
    var page = 1;
    var total = 0;
    final result = <OwnerProduct>[];
    do {
      final payload = await _api.get(
        '/products',
        query: {
          'page': '$page',
          'limit': '$_pageLimit',
          'isActive': 'true',
          if (search.trim().isNotEmpty) 'search': search.trim(),
        },
      );
      final json = _map(payload, 'Daftar produk');
      final rows = json['data'];
      if (rows is! List) {
        throw const ApiException('Respons daftar produk tidak valid.');
      }
      for (final row in rows) {
        if (row is! Map<String, dynamic>) {
          throw const ApiException('Respons daftar produk tidak valid.');
        }
        result.add(OwnerProduct.fromJson(row));
      }
      total = _requiredInteger(json['total'], 'jumlah produk');
      if (result.length < total && rows.isEmpty) {
        throw const ApiException(
            'Paginasi produk tidak menghasilkan data baru.');
      }
      page++;
    } while (result.length < total);
    return result;
  }

  @override
  Future<PagedSales> sales({
    int page = 1,
    int limit = 10,
    String search = '',
  }) async {
    final payload = await _api.get(
      '/sales',
      query: {
        'page': '$page',
        'limit': '$limit',
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final json = _map(payload, 'Riwayat transaksi');
    final rows = json['data'];
    if (rows is! List) {
      throw const ApiException('Respons riwayat transaksi tidak valid.');
    }
    final total = _requiredInteger(json['total'], 'jumlah transaksi');
    final responsePage = _requiredInteger(json['page'], 'halaman transaksi');
    final responseLimit = _requiredInteger(json['limit'], 'batas transaksi');
    if (rows.any((row) => row is! Map<String, dynamic>)) {
      throw const ApiException('Respons riwayat transaksi tidak valid.');
    }
    return PagedSales(
      sales: rows.cast<Map<String, dynamic>>().map(OwnerSale.fromJson).toList(),
      total: total,
      page: responsePage,
      limit: responseLimit,
    );
  }

  @override
  Future<OwnerSale> saleDetail(String id) async {
    final payload = await _api.get('/sales/$id');
    return OwnerSale.fromJson(_map(payload, 'Detail transaksi'));
  }

  @override
  Future<SalesReport> report(DateTime startDate, DateTime endDate) async {
    final payload = await _api.get(
      '/sales/reports/summary',
      query: {
        'startDate': startDate.toUtc().toIso8601String(),
        'endDate': endDate.toUtc().toIso8601String(),
        'groupBy': 'day',
      },
    );
    return SalesReport.fromJson(_map(payload, 'Laporan penjualan'));
  }

  @override
  Future<OwnerDashboardData> dashboard(DateTime now) async {
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1)).subtract(
          const Duration(milliseconds: 1),
        );
    final results = await Future.wait([
      report(start, end),
      products(),
      sales(page: 1, limit: 5),
    ]);
    final allProducts = results[1] as List<OwnerProduct>;
    final latestSales = (results[2] as PagedSales).sales;
    return OwnerDashboardData(
      report: results[0] as SalesReport,
      lowStockProducts:
          allProducts.where((product) => product.isLowStock).toList(),
      productCount: allProducts.length,
      latestSales: latestSales,
    );
  }

  Map<String, dynamic> _map(Object? value, String endpoint) {
    if (value is Map<String, dynamic>) return value;
    throw ApiException('Respons $endpoint tidak valid.');
  }

  int _requiredInteger(Object? value, String field) {
    if (value is num && value >= 0 && value == value.roundToDouble()) {
      return value.toInt();
    }
    throw ApiException('Respons API tidak memiliki $field yang valid.');
  }
}
