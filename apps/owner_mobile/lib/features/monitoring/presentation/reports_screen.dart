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
    final today = DateTime.now();
    _endDate = DateTime(today.year, today.month, today.day);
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
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _chooseRange,
                icon: const Icon(Icons.date_range),
                label: Text(
                  '${_dateLabel(_startDate)} – ${_dateLabel(_endDate)}',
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

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            MetricCard(
              title: 'Omzet periode',
              value: formatRupiah(report.totalRevenue),
              icon: Icons.payments_outlined,
              caption: '${report.transactionCount} transaksi',
            ),
            const SizedBox(height: 10),
            MetricCard(
              title: 'Rata-rata transaksi',
              value: formatRupiah(report.averageTransaction),
              icon: Icons.receipt_long_outlined,
            ),
            const SizedBox(height: 18),
            const _Heading(title: 'Metode pembayaran'),
            if (report.paymentMethods.isEmpty)
              const _EmptySection(
                  message: 'Tidak ada pembayaran pada periode ini.')
            else
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final method in report.paymentMethods)
                      ListTile(
                        leading:
                            const Icon(Icons.account_balance_wallet_outlined),
                        title: Text(method.method),
                        subtitle: Text('${method.count} transaksi'),
                        trailing: SizedBox(
                          width: 108,
                          child: Text(
                            formatRupiah(method.totalAmount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            const _Heading(title: 'Produk terlaris'),
            if (report.topProducts.isEmpty)
              const _EmptySection(
                  message: 'Belum ada penjualan pada periode ini.')
            else
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final product in report.topProducts)
                      ListTile(
                        leading: const Icon(Icons.medication_outlined),
                        title: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${product.code} · ${product.quantity} terjual',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: SizedBox(
                          width: 108,
                          child: Text(
                            formatRupiah(product.revenue),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            const _Heading(title: 'Tren penjualan harian'),
            if (report.trend.isEmpty)
              const _EmptySection(
                  message: 'Tidak ada transaksi pada periode ini.')
            else
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final point in report.trend)
                      ListTile(
                        leading: const Icon(Icons.trending_up),
                        title: Text(point.period),
                        subtitle: Text('${point.count} transaksi'),
                        trailing: SizedBox(
                          width: 108,
                          child: Text(
                            formatRupiah(point.totalAmount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Center(child: Text(message, textAlign: TextAlign.center)),
        ),
      );
}
