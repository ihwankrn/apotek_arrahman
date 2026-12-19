import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/networking/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../products/data/product_repository.dart';
import '../sales/data/receipt_pdf_service.dart';
import '../sales/data/sale_repository.dart';
import '../sales/models/sale.dart';
import 'application/dashboard_controller.dart';
import 'dashboard_formatters.dart';
import 'data/dashboard_repository.dart';
import 'widgets/dashboard_low_stock_panel.dart';
import 'widgets/dashboard_panel.dart';
import 'widgets/dashboard_recent_transactions_panel.dart';
import 'widgets/dashboard_sales_chart.dart';
import 'widgets/dashboard_summary_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.apiClient,
    this.canViewReports = true,
    this.userFullName,
    super.key,
  });

  final ApiClient apiClient;
  final bool canViewReports;
  final String? userFullName;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DashboardController(
      repository: DashboardRepository(
        saleRepository: SaleRepository(widget.apiClient),
        productRepository: ProductRepository(widget.apiClient),
      ),
      canViewReports: widget.canViewReports,
    );
    unawaited(_controller.fetch());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final horizontalPadding = constraints.maxWidth < 600 ? 18.0 : 28.0;
          final contentWidth = constraints.maxWidth - horizontalPadding * 2;
          final summaryColumns = contentWidth >= 1000
              ? 4
              : contentWidth >= 620
                  ? 2
                  : 1;
          const summarySpacing = 16.0;
          final summaryCardWidth =
              (contentWidth - summarySpacing * (summaryColumns - 1)) /
                  summaryColumns;
          final useSideBySidePanels = contentWidth >= 1080;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              26,
              horizontalPadding,
              32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DashboardHeader(
                  greeting: dashboardGreeting(now, name: widget.userFullName),
                  date: formatDashboardDate(now),
                  isLoading: _controller.isLoading,
                  onRefresh: () => unawaited(_controller.fetch()),
                ),
                const SizedBox(height: 24),
                _buildBody(
                  summaryCardWidth: summaryCardWidth,
                  summarySpacing: summarySpacing,
                  useSideBySidePanels: useSideBySidePanels,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody({
    required double summaryCardWidth,
    required double summarySpacing,
    required bool useSideBySidePanels,
  }) {
    final snapshot = _controller.snapshot;

    if (_controller.isLoading && snapshot == null) {
      return const SizedBox(
        height: 320,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_controller.errorMessage != null && snapshot == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4EAF0)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 38,
              color: AppColors.error,
            ),
            const SizedBox(height: 12),
            Text(
              _controller.errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => unawaited(_controller.fetch()),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (snapshot == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_controller.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _controller.errorMessage!,
              style: const TextStyle(color: AppColors.error, fontSize: 11),
            ),
          ),
        Wrap(
          spacing: summarySpacing,
          runSpacing: summarySpacing,
          children: [
            for (final metric in snapshot.summary)
              SizedBox(
                width: summaryCardWidth,
                child: DashboardSummaryCard(metric: metric),
              ),
          ],
        ),
        const SizedBox(height: 20),
        DashboardSalesChart(points: snapshot.weeklySales),
        const SizedBox(height: 20),
        if (useSideBySidePanels)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: DashboardRecentTransactionsPanel(
                  transactions: snapshot.recentTransactions,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    DashboardLowStockPanel(
                      products: snapshot.lowStockProducts,
                    ),
                    if (widget.canViewReports) ...[
                      const SizedBox(height: 20),
                      _DashboardTopProductsPanel(
                        products: snapshot.topProducts,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          )
        else
          Column(
            children: [
              DashboardRecentTransactionsPanel(
                transactions: snapshot.recentTransactions,
              ),
              const SizedBox(height: 20),
              DashboardLowStockPanel(
                products: snapshot.lowStockProducts,
              ),
              if (widget.canViewReports) ...[
                const SizedBox(height: 20),
                _DashboardTopProductsPanel(
                  products: snapshot.topProducts,
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.greeting,
    required this.date,
    required this.isLoading,
    required this.onRefresh,
  });

  final String greeting;
  final String date;
  final bool isLoading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Dashboard',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Pantau penjualan dan kondisi persediaan apotek hari ini.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
        ),
      ],
    );

    final dateBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.calendar_today_rounded,
            size: 17,
            color: AppColors.primary,
          ),
          const SizedBox(width: 9),
          Text(
            date,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 10),
          const DashboardStatusBadge(
            label: 'DATA LIVE',
            color: AppColors.success,
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Segarkan dashboard',
            visualDensity: VisualDensity.compact,
            onPressed: isLoading ? null : onRefresh,
            icon: isLoading
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 18),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: heading),
              const SizedBox(width: 20),
              dateBadge,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            const SizedBox(height: 14),
            dateBadge,
          ],
        );
      },
    );
  }
}

class _DashboardTopProductsPanel extends StatelessWidget {
  const _DashboardTopProductsPanel({required this.products});

  final List<TopSellingProduct> products;

  @override
  Widget build(BuildContext context) {
    return DashboardPanel(
      title: 'Produk Terlaris',
      subtitle: 'Berdasarkan kuantitas terjual 7 hari terakhir',
      trailing: DashboardStatusBadge(
        label: '${products.length} produk',
        color: AppColors.primary,
      ),
      child: products.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Belum ada data produk terjual.',
                  style: TextStyle(color: AppColors.textHint, fontSize: 12),
                ),
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < products.length; index++) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                products[index].productName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                products[index].productCode,
                                style: const TextStyle(
                                  color: AppColors.textHint,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${products[index].totalQuantity} terjual',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatReceiptCurrency(
                                products[index].totalRevenue,
                              ),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (index != products.length - 1)
                    const Divider(height: 1, color: Color(0xFFEEF1F4)),
                ],
              ],
            ),
    );
  }
}
