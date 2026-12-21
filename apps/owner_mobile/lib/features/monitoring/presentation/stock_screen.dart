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
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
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
                        hintText: 'Cari nama, kode, atau barcode produk',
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
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    setState(() {
                      _lowStockOnly = !_lowStockOnly;
                    });
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _lowStockOnly
                          ? OwnerColors.amber
                          : OwnerColors.blueSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _lowStockOnly
                            ? OwnerColors.amber
                            : OwnerColors.border,
                      ),
                    ),
                    child: Icon(
                      Icons.filter_alt_rounded,
                      color: _lowStockOnly ? Colors.white : OwnerColors.blue,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_lowStockOnly)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: OwnerColors.amberSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Menampilkan stok menipis & habis saja',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: OwnerColors.amber,
                    ),
                  ),
                ),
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
                  color: OwnerColors.blue,
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => OwnerCard(
                      child: ProductTile(product: products[index]),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
}
