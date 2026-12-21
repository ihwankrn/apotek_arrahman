import 'package:flutter/material.dart';

import '../data/monitoring_repository.dart';
import '../models/monitoring_models.dart';
import 'monitoring_widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({required this.repository, super.key});

  final OwnerMonitoringGateway repository;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late DateTime _startDate;
  late DateTime _endDate;
  late Future<SalesReport> _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _endDate = DateTime(now.year, now.month, now.day);
    _startDate = _endDate.subtract(const Duration(days: 6));
    _report = _loadReport();
  }

  DateTime get _rangeEnd => _endDate
      .add(const Duration(days: 1))
      .subtract(const Duration(milliseconds: 1));

  Future<SalesReport> _loadReport() =>
      widget.repository.report(_startDate, _rangeEnd);

  Future<void> _refresh() async {
    final request = _loadReport();
    setState(() {
      _report = request;
    });
    await request;
  }

  Future<void> _chooseRange() async {
    final today = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      helpText: 'Pilih periode laporan',
      saveText: 'Terapkan',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _startDate = DateTime(
        selected.start.year,
        selected.start.month,
        selected.start.day,
      );
      _endDate = DateTime(
        selected.end.year,
        selected.end.month,
        selected.end.day,
      );
      _report = _loadReport();
    });
  }

  String _dateLabel(DateTime date) => '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: OwnerCard(
              borderRadius: 14,
              child: InkWell(
                onTap: _chooseRange,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: OwnerColors.blue,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_dateLabel(_startDate)} – ${_dateLabel(_endDate)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: OwnerColors.textDark,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: OwnerColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<SalesReport>(
              future: _report,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingBody();
                }
                if (snapshot.hasError) {
                  return AsyncStateView(
                    error: snapshot.error!,
                    onRetry: () {
                      setState(() {
                        _report = _loadReport();
                      });
                    },
                  );
                }
                return _ReportContent(
                  report: snapshot.data!,
                  onRefresh: _refresh,
                );
              },
            ),
          ),
        ],
      );
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({
    required this.report,
    required this.onRefresh,
  });

  final SalesReport report;
  final Future<void> Function() onRefresh;

  static const _chartColors = [
    OwnerColors.blue,
    OwnerColors.purple,
    OwnerColors.green,
    OwnerColors.amber,
  ];

  @override
  Widget build(BuildContext context) {
    final totalItemsSold = report.topProducts.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final totalPayment = report.paymentMethods.fold<double>(
      0,
      (sum, m) => sum + m.totalAmount,
    );

    return RefreshIndicator(
      color: OwnerColors.blue,
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          // Hero Omzet Card
          OwnerCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Omzet',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: OwnerColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatRupiah(report.totalRevenue),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: OwnerColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: OwnerColors.greenSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${report.transactionCount} transaksi · Rata-rata ${formatRupiah(report.averageTransaction)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: OwnerColors.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const _MiniBarDecoration(),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Metode Pembayaran Donut Chart
          OwnerCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Metode Pembayaran',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: OwnerColors.textDark,
                  ),
                ),
                const SizedBox(height: 14),
                if (report.paymentMethods.isEmpty)
                  const _InlineEmpty(
                    message: 'Tidak ada pembayaran pada periode ini.',
                  )
                else
                  Row(
                    children: [
                      PaymentDonutChart(
                        values: report.paymentMethods
                            .map((m) => m.totalAmount)
                            .toList(),
                        colors: _chartColors,
                        size: 104,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          children: [
                            for (final entry
                                in report.paymentMethods.asMap().entries)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: _chartColors[
                                            entry.key % _chartColors.length],
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entry.value.method,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: OwnerColors.textDark,
                                            ),
                                          ),
                                          Text(
                                            '${formatRupiah(entry.value.totalAmount)} (${totalPayment > 0 ? ((entry.value.totalAmount / totalPayment) * 100).round() : 0}%)',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: OwnerColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Ringkasan Card
          OwnerCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: OwnerColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                _SummaryRow(
                  icon: Icons.shopping_cart_outlined,
                  label: 'Total Transaksi',
                  value: '${report.transactionCount}',
                ),
                const Divider(height: 18),
                _SummaryRow(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Item Produk Terlaris',
                  value: '$totalItemsSold',
                ),
                const Divider(height: 18),
                _SummaryRow(
                  icon: Icons.analytics_outlined,
                  label: 'Rata-rata Transaksi',
                  value: formatRupiah(report.averageTransaction),
                ),
                if (report.transactionCount == 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: OwnerColors.blueSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: OwnerColors.blue,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Belum ada transaksi pada periode ini.',
                            style: TextStyle(
                              fontSize: 12,
                              color: OwnerColors.blueDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _Heading(title: 'Produk terlaris'),
          if (report.topProducts.isEmpty)
            const OwnerCard(
              padding: EdgeInsets.all(16),
              child: _InlineEmpty(
                message: 'Belum ada penjualan pada periode ini.',
              ),
            )
          else
            OwnerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in report.topProducts.asMap().entries)
                    Column(
                      children: [
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: OwnerColors.greenSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.medication_rounded,
                              color: OwnerColors.green,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            entry.value.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            '${entry.value.code} · ${entry.value.quantity} terjual',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            formatRupiah(entry.value.revenue),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: OwnerColors.textDark,
                            ),
                          ),
                        ),
                        if (entry.key < report.topProducts.length - 1)
                          const Divider(height: 1),
                      ],
                    ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const _Heading(title: 'Tren penjualan harian'),
          if (report.trend.isEmpty)
            const OwnerCard(
              padding: EdgeInsets.all(16),
              child: _InlineEmpty(
                message: 'Tidak ada transaksi pada periode ini.',
              ),
            )
          else
            OwnerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in report.trend.asMap().entries)
                    Column(
                      children: [
                        ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: OwnerColors.blueSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.trending_up_rounded,
                              color: OwnerColors.blue,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            entry.value.period,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            '${entry.value.count} transaksi',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            formatRupiah(entry.value.totalAmount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: OwnerColors.blueDark,
                            ),
                          ),
                        ),
                        if (entry.key < report.trend.length - 1)
                          const Divider(height: 1),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniBarDecoration extends StatelessWidget {
  const _MiniBarDecoration();

  @override
  Widget build(BuildContext context) {
    const heights = [18.0, 26.0, 34.0, 42.0, 50.0];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < heights.length; i++) ...[
          Container(
            width: 8,
            height: heights[i],
            decoration: BoxDecoration(
              color: OwnerColors.blue.withValues(alpha: 0.14 + (i * 0.08)),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          if (i < heights.length - 1) const SizedBox(width: 4),
        ],
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: OwnerColors.blue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: OwnerColors.textMuted,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: OwnerColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: OwnerColors.textDark,
          ),
        ),
      );
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Icon(Icons.inbox_rounded, color: OwnerColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: OwnerColors.textMuted,
              ),
            ),
          ),
        ],
      );
}
