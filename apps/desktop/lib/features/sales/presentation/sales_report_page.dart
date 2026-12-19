import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/sales_report_controller.dart';
import '../data/receipt_pdf_service.dart';
import '../data/sale_repository.dart';
import '../models/sale.dart';

class SalesReportPage extends StatefulWidget {
  const SalesReportPage({
    required this.apiClient,
    this.canViewReports = true,
    super.key,
  });

  final ApiClient apiClient;
  final bool canViewReports;

  @override
  State<SalesReportPage> createState() => _SalesReportPageState();
}

class _SalesReportPageState extends State<SalesReportPage> {
  late final SalesReportController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SalesReportController(
      repository: SaleRepository(widget.apiClient),
    );
    if (widget.canViewReports) {
      unawaited(_controller.fetch());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: DateTimeRange(
        start: _controller.startDate,
        end: _controller.endDate,
      ),
    );
    if (picked == null) return;
    await _controller.setCustomRange(picked.start, picked.end);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canViewReports) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 48, color: AppColors.warning),
              SizedBox(height: 12),
              Text(
                'Akses Laporan Dibatasi',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Laporan penjualan hanya dapat diakses oleh role OWNER.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final horizontalPadding = compact ? 18.0 : 28.0;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              24,
              horizontalPadding,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Laporan Penjualan',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Periode: ${DateFormat('dd/MM/yyyy').format(_controller.startDate)} - ${DateFormat('dd/MM/yyyy').format(_controller.endDate)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...ReportPeriodPreset.values.map((preset) {
                      final selected = _controller.preset == preset;
                      return ChoiceChip(
                        label: Text(preset.label),
                        selected: selected,
                        onSelected: _controller.isLoading
                            ? null
                            : (_) {
                                if (preset == ReportPeriodPreset.custom) {
                                  unawaited(_pickCustomRange());
                                } else {
                                  unawaited(_controller.selectPreset(preset));
                                }
                              },
                      );
                    }),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: _controller.groupBy,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kelompokkan',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'day', child: Text('Harian')),
                          DropdownMenuItem(
                              value: 'week', child: Text('Mingguan')),
                          DropdownMenuItem(
                              value: 'month', child: Text('Bulanan')),
                        ],
                        onChanged: _controller.isLoading
                            ? null
                            : (val) {
                                if (val != null) {
                                  unawaited(_controller.setGroupBy(val));
                                }
                              },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Segarkan laporan',
                      onPressed: _controller.isLoading
                          ? null
                          : () => unawaited(_controller.fetch()),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildBody(compact),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(bool compact) {
    if (_controller.isLoading && _controller.summary == null) {
      return const SizedBox(
        height: 260,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_controller.errorMessage != null && _controller.summary == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 34, color: AppColors.error),
            const SizedBox(height: 10),
            Text(
              _controller.errorMessage!,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => unawaited(_controller.fetch()),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final summary = _controller.summary;
    if (summary == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _KpiCard(
              label: 'Total Omzet',
              value: formatReceiptCurrency(summary.totalRevenue),
              icon: Icons.payments_outlined,
              color: AppColors.primary,
            ),
            _KpiCard(
              label: 'Jumlah Transaksi',
              value: '${summary.transactionCount}',
              icon: Icons.receipt_long_rounded,
              color: AppColors.accent,
            ),
            _KpiCard(
              label: 'Rata-rata Transaksi',
              value: formatReceiptCurrency(summary.averageTransaction),
              icon: Icons.analytics_outlined,
              color: AppColors.success,
            ),
          ],
        ),
        const SizedBox(height: 18),
        _ReportPanel(
          title: 'Grafik Penjualan',
          child: summary.trend.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Belum ada data penjualan pada periode ini.',
                      style: TextStyle(color: AppColors.textHint, fontSize: 12),
                    ),
                  ),
                )
              : _TrendChart(points: summary.trend),
        ),
        const SizedBox(height: 18),
        if (compact) ...[
          _PaymentBreakdownPanel(items: summary.paymentMethodBreakdown),
          const SizedBox(height: 16),
          _TopProductsPanel(items: summary.topProducts),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _PaymentBreakdownPanel(
                  items: summary.paymentMethodBreakdown,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _TopProductsPanel(items: summary.topProducts),
              ),
            ],
          ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportPanel extends StatelessWidget {
  const _ReportPanel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points});

  final List<SalesTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxAmount = points.fold<double>(
      1,
      (max, p) => p.totalAmount > max ? p.totalAmount : max,
    );
    return Column(
      children: points.map((p) {
        final ratio = (p.totalAmount / maxAmount).clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(
                width: 90,
                child: Text(
                  p.period,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 12,
                  borderRadius: BorderRadius.circular(6),
                  backgroundColor: AppColors.surfaceVariant,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: Text(
                  '${formatReceiptCurrency(p.totalAmount)} (${p.count})',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _PaymentBreakdownPanel extends StatelessWidget {
  const _PaymentBreakdownPanel({required this.items});

  final List<PaymentMethodBreakdown> items;

  @override
  Widget build(BuildContext context) {
    return _ReportPanel(
      title: 'Distribusi Metode Pembayaran',
      child: items.isEmpty
          ? const Text(
              'Belum ada data metode pembayaran.',
              style: TextStyle(color: AppColors.textHint, fontSize: 12),
            )
          : Column(
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item.paymentMethod.label} (${item.count}x)',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            formatReceiptCurrency(item.totalAmount),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
    );
  }
}

class _TopProductsPanel extends StatelessWidget {
  const _TopProductsPanel({required this.items});

  final List<TopSellingProduct> items;

  @override
  Widget build(BuildContext context) {
    return _ReportPanel(
      title: 'Produk Terlaris',
      child: items.isEmpty
          ? const Text(
              'Belum ada data produk terjual.',
              style: TextStyle(color: AppColors.textHint, fontSize: 12),
            )
          : Column(
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.productName} (${item.productCode})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${item.totalQuantity} terjual · ${formatReceiptCurrency(item.totalRevenue)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
    );
  }
}
