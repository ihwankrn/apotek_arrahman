import 'dart:async';

import 'package:flutter/material.dart';

import '../data/monitoring_repository.dart';
import '../models/monitoring_models.dart';
import 'monitoring_widgets.dart';
import 'sale_detail_screen.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({required this.repository, super.key});

  final OwnerMonitoringGateway repository;

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  int _page = 1;
  late Future<PagedSales> _sales;

  @override
  void initState() {
    super.initState();
    _sales = _load();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<PagedSales> _load() => widget.repository.sales(
        page: _page,
        limit: 10,
        search: _searchController.text,
      );

  void _search(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _page = 1;
        _sales = _load();
      });
    });
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() {
      _sales = request;
    });
    await request;
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _sales = _load();
    });
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: OwnerColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0E56C6),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _search,
                decoration: InputDecoration(
                  hintText: 'Cari nomor invoice atau pelanggan',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: OwnerColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: OwnerColors.blue,
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      _search('');
                    },
                    icon: const Icon(
                      Icons.clear_rounded,
                      color: OwnerColors.textMuted,
                    ),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<PagedSales>(
              future: _sales,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingBody();
                }
                if (snapshot.hasError) {
                  return AsyncStateView(
                    error: snapshot.error!,
                    onRetry: () {
                      setState(() {
                        _sales = _load();
                      });
                    },
                  );
                }
                final page = snapshot.data!;
                if (page.sales.isEmpty) {
                  return const AsyncStateView(
                    error: '',
                    emptyMessage: 'Belum ada transaksi yang sesuai.',
                    onRetry: _noop,
                  );
                }

                final pageRevenue = page.sales.fold<double>(
                  0,
                  (sum, sale) => sum + sale.totalAmount,
                );

                return RefreshIndicator(
                  color: OwnerColors.blue,
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    children: [
                      OwnerCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MiniSummaryItem(
                                icon: Icons.trending_up_rounded,
                                iconColor: OwnerColors.blue,
                                bgColor: OwnerColors.blueSoft,
                                label: 'Total Transaksi',
                                value: '${page.total} Transaksi',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: OwnerColors.border,
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: _MiniSummaryItem(
                                  icon: Icons.account_balance_wallet_rounded,
                                  iconColor: OwnerColors.blueDark,
                                  bgColor: OwnerColors.blueSoft,
                                  label: 'Omzet Halaman',
                                  value: formatRupiah(pageRevenue),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final sale in page.sales) ...[
                        OwnerCard(
                          child: SaleListTile(
                            sale: sale,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => SaleDetailScreen(
                                  repository: widget.repository,
                                  saleId: sale.id,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      _Pagination(
                        page: page,
                        onPrevious: () => _changePage(_page - 1),
                        onNext: () => _changePage(_page + 1),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );
}

void _noop() {}

class _MiniSummaryItem extends StatelessWidget {
  const _MiniSummaryItem({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: iconColor, size: 19),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: OwnerColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: OwnerColors.textDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Pagination extends StatelessWidget {
  const _Pagination({
    required this.page,
    required this.onPrevious,
    required this.onNext,
  });

  final PagedSales page;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: OwnerCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: page.page > 1 ? onPrevious : null,
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: 'Halaman sebelumnya',
              ),
              Flexible(
                child: Text(
                  'Halaman ${page.page} · ${page.total} transaksi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: OwnerColors.textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: page.hasNextPage ? onNext : null,
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: 'Halaman berikutnya',
              ),
            ],
          ),
        ),
      );
}
