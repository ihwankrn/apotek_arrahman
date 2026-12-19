import 'package:flutter/material.dart';

import '../data/monitoring_repository.dart';
import 'monitoring_widgets.dart';
import 'sale_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({required this.repository, super.key});

  final OwnerMonitoringGateway repository;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<OwnerDashboardData> _dashboard;

  @override
  void initState() {
    super.initState();
    _dashboard = widget.repository.dashboard(DateTime.now());
  }

  Future<void> _refresh() async {
    final request = widget.repository.dashboard(DateTime.now());
    setState(() {
      _dashboard = request;
    });
    await request;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<OwnerDashboardData>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingBody();
        }
        if (snapshot.hasError) {
          return AsyncStateView(
            error: snapshot.error!,
            onRetry: () {
              setState(() {
                _dashboard = widget.repository.dashboard(DateTime.now());
              });
            },
          );
        }

        final data = snapshot.data!;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Ringkasan hari ini',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth < 430 ? 1 : 2;
                  final width =
                      (constraints.maxWidth - 12 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          title: 'Omzet hari ini',
                          value: formatRupiah(data.report.totalRevenue),
                          icon: Icons.payments_outlined,
                          caption: '${data.report.transactionCount} transaksi',
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          title: 'Rata-rata transaksi',
                          value: formatRupiah(data.report.averageTransaction),
                          icon: Icons.receipt_long_outlined,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          title: 'Produk aktif',
                          value: '${data.productCount}',
                          icon: Icons.medication_outlined,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          title: 'Stok hampir habis',
                          value: '${data.lowStockProducts.length}',
                          icon: Icons.warning_amber_outlined,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              _SectionHeading(
                title: 'Stok perlu diperhatikan',
                count: data.lowStockProducts.length,
              ),
              if (data.lowStockProducts.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.check_circle_outline),
                    title: Text('Tidak ada produk di bawah batas minimum.'),
                  ),
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final product in data.lowStockProducts
                          .take(5)
                          .toList()
                          .asMap()
                          .entries)
                        Column(
                          children: [
                            ProductTile(product: product.value),
                            if (product.key <
                                data.lowStockProducts.take(5).length - 1)
                              const Divider(height: 1),
                          ],
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 22),
              _SectionHeading(
                title: 'Transaksi terbaru',
                count: data.latestSales.length,
              ),
              if (data.latestSales.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.inbox_outlined),
                    title: Text('Belum ada transaksi hari ini.'),
                  ),
                )
              else
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in data.latestSales.asMap().entries)
                        Column(
                          children: [
                            SaleListTile(
                              sale: entry.value,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => SaleDetailScreen(
                                    repository: widget.repository,
                                    saleId: entry.value.id,
                                  ),
                                ),
                              ),
                            ),
                            if (entry.key < data.latestSales.length - 1)
                              const Divider(height: 1),
                          ],
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Text('$count'),
          ],
        ),
      );
}
