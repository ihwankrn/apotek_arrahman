import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../products/data/product_repository.dart';
import '../../sales/data/sale_repository.dart';
import '../../sales/models/sale.dart';
import '../dashboard_formatters.dart';
import 'dashboard_mock_data.dart';

class DashboardSnapshot {
  const DashboardSnapshot({
    required this.summary,
    required this.weeklySales,
    required this.recentTransactions,
    required this.lowStockProducts,
    required this.topProducts,
    required this.loadedAt,
  });

  final List<DashboardSummaryMetric> summary;
  final List<DashboardSalesPoint> weeklySales;
  final List<DashboardTransaction> recentTransactions;
  final List<DashboardLowStockProduct> lowStockProducts;
  final List<TopSellingProduct> topProducts;
  final DateTime loadedAt;
}

class DashboardRepository {
  const DashboardRepository({
    required SaleRepository saleRepository,
    required ProductRepository productRepository,
  })  : _saleRepository = saleRepository,
        _productRepository = productRepository;

  final SaleRepository _saleRepository;
  final ProductRepository _productRepository;

  Future<DashboardSnapshot> fetchDashboard({
    required bool canViewReports,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day, 0, 0, 0);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final weekStartDay = now.subtract(const Duration(days: 6));
    final weekStart = DateTime(
      weekStartDay.year,
      weekStartDay.month,
      weekStartDay.day,
      0,
      0,
      0,
    );

    final productsFuture = _productRepository.fetch(
      page: 1,
      limit: 100,
      isActive: true,
    );
    final recentSalesFuture = _saleRepository.fetchSales(
      page: 1,
      limit: 10,
      startDate: todayStart,
      endDate: todayEnd,
    );

    late final double todayRevenue;
    late final int todayTransactionCount;
    late final int todayProductsSold;
    late final List<DashboardSalesPoint> weeklySales;
    late final List<TopSellingProduct> topProducts;

    if (canViewReports) {
      final results = await Future.wait<Object>([
        productsFuture,
        recentSalesFuture,
        _saleRepository.fetchReportSummary(
          startDate: todayStart,
          endDate: todayEnd,
          groupBy: 'day',
        ),
        _saleRepository.fetchReportSummary(
          startDate: weekStart,
          endDate: todayEnd,
          groupBy: 'day',
        ),
      ]);

      final productsPage = results[0] as dynamic;
      final recentSalesPage = results[1] as SalePage;
      final todayReport = results[2] as SalesReportSummary;
      final weekReport = results[3] as SalesReportSummary;

      todayRevenue = todayReport.totalRevenue;
      todayTransactionCount = todayReport.transactionCount;
      todayProductsSold = todayReport.topProducts.fold<int>(
        0,
        (sum, item) => sum + item.totalQuantity,
      );
      weeklySales = _buildSevenDayPoints(weekStart, weekReport.trend);
      topProducts = weekReport.topProducts.take(5).toList(growable: false);

      return _assembleSnapshot(
        now: now,
        todayRevenue: todayRevenue,
        todayTransactionCount: todayTransactionCount,
        todayProductsSold: todayProductsSold,
        weeklySales: weeklySales,
        recentSales: recentSalesPage.items,
        products: productsPage.items,
        topProducts: topProducts,
      );
    } else {
      final results = await Future.wait<Object>([
        productsFuture,
        recentSalesFuture,
        _saleRepository.fetchSales(
          page: 1,
          limit: 100,
          startDate: weekStart,
          endDate: todayEnd,
        ),
      ]);

      final productsPage = results[0] as dynamic;
      final recentSalesPage = results[1] as SalePage;
      final weekSalesPage = results[2] as SalePage;

      final todayCompleted = recentSalesPage.items
          .where((s) => s.status == SaleStatus.completed)
          .toList();
      todayRevenue = todayCompleted.fold<double>(
        0,
        (sum, s) => sum + s.totalAmount,
      );
      todayTransactionCount = recentSalesPage.total;
      todayProductsSold = todayCompleted.fold<int>(
        0,
        (sum, s) =>
            sum + s.items.fold<int>(0, (itemSum, i) => itemSum + i.quantity),
      );

      final trendByDay = <String, double>{};
      for (final sale in weekSalesPage.items) {
        if (sale.status != SaleStatus.completed) continue;
        final key = DateFormat('yyyy-MM-dd').format(sale.createdAt);
        trendByDay[key] = (trendByDay[key] ?? 0) + sale.totalAmount;
      }
      final syntheticTrend = trendByDay.entries
          .map(
            (e) => SalesTrendPoint(
              period: e.key,
              count: 1,
              totalAmount: e.value,
            ),
          )
          .toList(growable: false);

      weeklySales = _buildSevenDayPoints(weekStart, syntheticTrend);
      topProducts = const [];

      return _assembleSnapshot(
        now: now,
        todayRevenue: todayRevenue,
        todayTransactionCount: todayTransactionCount,
        todayProductsSold: todayProductsSold,
        weeklySales: weeklySales,
        recentSales: recentSalesPage.items,
        products: productsPage.items,
        topProducts: topProducts,
      );
    }
  }

  List<DashboardSalesPoint> _buildSevenDayPoints(
    DateTime weekStart,
    List<SalesTrendPoint> trend,
  ) {
    final map = <String, int>{};
    for (final point in trend) {
      map[point.period] = point.totalAmount.round();
    }
    return List<DashboardSalesPoint>.generate(7, (index) {
      final day = weekStart.add(Duration(days: index));
      final key = DateFormat('yyyy-MM-dd').format(day);
      return DashboardSalesPoint(
        date: DateTime(day.year, day.month, day.day),
        amount: map[key] ?? 0,
      );
    }, growable: false);
  }

  DashboardSnapshot _assembleSnapshot({
    required DateTime now,
    required double todayRevenue,
    required int todayTransactionCount,
    required int todayProductsSold,
    required List<DashboardSalesPoint> weeklySales,
    required List<Sale> recentSales,
    required List<dynamic> products,
    required List<TopSellingProduct> topProducts,
  }) {
    final lowStockAll = products
        .where((p) => (p.stock as int) <= (p.minimumStock as int))
        .toList()
      ..sort((a, b) => (a.stock as int).compareTo(b.stock as int));

    final lowStockProducts = lowStockAll
        .take(5)
        .map(
          (p) => DashboardLowStockProduct(
            name: p.name as String,
            category: p.category.name as String,
            availableStock: p.stock as int,
            minimumStock: p.minimumStock as int,
            unit: p.baseUnit.symbol as String,
          ),
        )
        .toList(growable: false);

    final recentTransactions = recentSales
        .take(5)
        .map(
          (s) => DashboardTransaction(
            id: s.invoiceNumber,
            time: DateFormat('HH:mm').format(s.createdAt),
            productCount:
                s.items.fold<int>(0, (sum, item) => sum + item.quantity),
            total: s.totalAmount.round(),
            status: s.status == SaleStatus.completed
                ? DashboardTransactionStatus.completed
                : DashboardTransactionStatus.processing,
          ),
        )
        .toList(growable: false);

    final summary = <DashboardSummaryMetric>[
      DashboardSummaryMetric(
        label: 'Omzet Hari Ini',
        value: formatCompactDashboardCurrency(todayRevenue.round()),
        detail: 'Total penjualan selesai hari ini',
        icon: Icons.payments_outlined,
        color: AppColors.primary,
      ),
      DashboardSummaryMetric(
        label: 'Transaksi Hari Ini',
        value: '$todayTransactionCount',
        detail: 'Transaksi tercatat hari ini',
        icon: Icons.point_of_sale_rounded,
        color: AppColors.accent,
      ),
      DashboardSummaryMetric(
        label: 'Produk Terjual',
        value: '$todayProductsSold',
        detail: 'Unit terjual hari ini',
        icon: Icons.shopping_bag_outlined,
        color: const Color(0xFF6655B8),
      ),
      DashboardSummaryMetric(
        label: 'Stok Menipis',
        value: '${lowStockAll.length}',
        detail: 'Produk di bawah / sama batas minimum',
        icon: Icons.inventory_2_outlined,
        color: AppColors.warning,
      ),
    ];

    return DashboardSnapshot(
      summary: summary,
      weeklySales: weeklySales,
      recentTransactions: recentTransactions,
      lowStockProducts: lowStockProducts,
      topProducts: topProducts,
      loadedAt: now,
    );
  }
}
