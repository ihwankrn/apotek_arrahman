import 'package:flutter/material.dart';

import '../data/monitoring_repository.dart';
import 'monitoring_widgets.dart';
import 'sale_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.repository,
    this.ownerName = 'Owner',
    this.onNavigate,
    super.key,
  });

  final OwnerMonitoringGateway repository;
  final String ownerName;
  final ValueChanged<int>? onNavigate;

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
        final lowCount = data.lowStockProducts.length;
        return RefreshIndicator(
          color: OwnerColors.blue,
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            children: [
              // Welcome Banner Card
              OwnerCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Selamat Datang, ${widget.ownerName}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: OwnerColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ringkasan hari ini',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: OwnerColors.blue,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Pantau bisnis apotek Anda dengan mudah',
                            style: TextStyle(
                              fontSize: 12,
                              color: OwnerColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFE8F1FE), Color(0xFFD5E6FD)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 32,
                        color: OwnerColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // 2x2 Metric Grid
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth < 300 ? 1 : 2;
                  const gap = 12.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          compact: true,
                          title: 'Omzet Hari Ini',
                          value: formatRupiah(data.report.totalRevenue),
                          caption: '${data.report.transactionCount} transaksi',
                          icon: Icons.trending_up_rounded,
                          accentColor: OwnerColors.blue,
                          softBgColor: OwnerColors.blueSoft,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          compact: true,
                          title: 'Rata-rata Transaksi',
                          value: formatRupiah(data.report.averageTransaction),
                          caption: '${data.report.transactionCount} Transaksi',
                          icon: Icons.receipt_long_rounded,
                          accentColor: OwnerColors.purple,
                          softBgColor: OwnerColors.purpleSoft,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          compact: true,
                          title: 'Produk Aktif',
                          value: '${data.productCount} Produk',
                          icon: Icons.medication_rounded,
                          accentColor: OwnerColors.green,
                          softBgColor: OwnerColors.greenSoft,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: MetricCard(
                          compact: true,
                          title: 'Stok Hampir Habis',
                          value: '$lowCount Produk',
                          icon: Icons.warning_amber_rounded,
                          accentColor: lowCount > 0
                              ? OwnerColors.amber
                              : OwnerColors.green,
                          softBgColor: lowCount > 0
                              ? OwnerColors.amberSoft
                              : OwnerColors.greenSoft,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
              // Quick Menu Utama 2x2
              const _SectionHeading(title: 'Menu Utama'),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth < 300 ? 1 : 2;
                  const gap = 12.0;
                  final width =
                      (constraints.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      SizedBox(
                        width: width,
                        child: _QuickMenuTile(
                          label: 'Stok Barang',
                          icon: Icons.inventory_2_rounded,
                          color: OwnerColors.blue,
                          bgColor: OwnerColors.blueSoft,
                          onTap: () => widget.onNavigate?.call(1),
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _QuickMenuTile(
                          label: 'Riwayat Penjualan',
                          icon: Icons.receipt_long_rounded,
                          color: OwnerColors.purple,
                          bgColor: OwnerColors.purpleSoft,
                          onTap: () => widget.onNavigate?.call(2),
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _QuickMenuTile(
                          label: 'Laporan Penjualan',
                          icon: Icons.bar_chart_rounded,
                          color: OwnerColors.green,
                          bgColor: OwnerColors.greenSoft,
                          onTap: () => widget.onNavigate?.call(3),
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _QuickMenuTile(
                          label: 'Segarkan Data',
                          icon: Icons.refresh_rounded,
                          color: OwnerColors.amber,
                          bgColor: OwnerColors.amberSoft,
                          onTap: _refresh,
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
                const OwnerCard(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: OwnerColors.green,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tidak ada produk di bawah batas minimum.',
                          style: TextStyle(color: OwnerColors.textDark),
                        ),
                      ),
                    ],
                  ),
                )
              else
                OwnerCard(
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
                const OwnerCard(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.inbox_rounded, color: OwnerColors.textMuted),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Belum ada transaksi hari ini.',
                          style: TextStyle(color: OwnerColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                )
              else
                OwnerCard(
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
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _QuickMenuTile extends StatelessWidget {
  const _QuickMenuTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OwnerCard(
      borderRadius: 16,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: OwnerColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: OwnerColors.textDark,
                ),
              ),
            ),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: OwnerColors.blueSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: OwnerColors.blue,
                  ),
                ),
              ),
          ],
        ),
      );
}
