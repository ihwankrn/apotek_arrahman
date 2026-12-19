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
  static const _pageSize = 10;
  late Future<PagedSales> _sales;

  @override
  void initState() {
    super.initState();
    _sales = _load();
  }

  Future<PagedSales> _load() => widget.repository.sales(
        page: _page,
        limit: _pageSize,
        search: _searchController.text,
      );

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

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
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _search,
              decoration: InputDecoration(
                hintText: 'Cari nomor invoice atau pelanggan',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () {
                    _searchController.clear();
                    _search('');
                  },
                  icon: const Icon(Icons.clear),
                ),
                border: const OutlineInputBorder(),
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
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: page.sales.length + 1,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == page.sales.length) {
                        return _Pagination(
                          page: page,
                          onPrevious: () => _changePage(_page - 1),
                          onNext: () => _changePage(_page + 1),
                        );
                      }
                      final sale = page.sales[index];
                      return SaleListTile(
                        sale: sale,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SaleDetailScreen(
                              repository: widget.repository,
                              saleId: sale.id,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      );
}

void _noop() {}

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
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: page.page > 1 ? onPrevious : null,
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Halaman sebelumnya',
            ),
            Flexible(
              child: Text(
                'Halaman ${page.page} · ${page.total} transaksi',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              onPressed: page.hasNextPage ? onNext : null,
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Halaman berikutnya',
            ),
          ],
        ),
      );
}
