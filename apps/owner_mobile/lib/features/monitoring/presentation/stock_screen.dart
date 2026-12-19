import 'dart:async';

import 'package:flutter/material.dart';

import '../data/monitoring_repository.dart';
import '../models/monitoring_models.dart';
import 'monitoring_widgets.dart';

class StockScreen extends StatefulWidget {
  const StockScreen({required this.repository, super.key});

  final OwnerMonitoringGateway repository;

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final _searchController = TextEditingController();
  Timer? _searchTimer;
  late Future<List<OwnerProduct>> _products;
  bool _lowStockOnly = false;

  @override
  void initState() {
    super.initState();
    _products = widget.repository.products();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        setState(() {
          _products = widget.repository.products(search: value);
        });
      }
    });
  }

  Future<void> _refresh() async {
    final request = widget.repository.products(search: _searchController.text);
    setState(() {
      _products = request;
    });
    await request;
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _search,
                  decoration: InputDecoration(
                    hintText: 'Cari nama, kode, atau barcode produk',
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
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilterChip(
                    label: const Text('Hampir habis'),
                    selected: _lowStockOnly,
                    onSelected: (value) =>
                        setState(() => _lowStockOnly = value),
                    avatar: const Icon(Icons.warning_amber_outlined, size: 18),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<OwnerProduct>>(
              future: _products,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingBody();
                }
                if (snapshot.hasError) {
                  return AsyncStateView(
                    error: snapshot.error!,
                    onRetry: () {
                      setState(() {
                        _products = widget.repository.products(
                          search: _searchController.text,
                        );
                      });
                    },
                  );
                }
                final all = snapshot.data!;
                final products = _lowStockOnly
                    ? all.where((product) => product.isLowStock).toList()
                    : all;
                if (products.isEmpty) {
                  return AsyncStateView(
                    error: '',
                    emptyMessage: _lowStockOnly
                        ? 'Tidak ada produk yang hampir habis.'
                        : 'Produk tidak ditemukan.',
                    onRetry: () {},
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) => ProductTile(
                      product: products[index],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
}
