import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/models/product.dart';
import '../application/pos_controller.dart';
import '../data/sale_repository.dart';
import '../models/sale.dart';
import 'sale_summary_dialog.dart';

class PosPage extends StatefulWidget {
  const PosPage({
    required this.apiClient,
    this.canUsePos = true,
    super.key,
  });

  final ApiClient apiClient;
  final bool canUsePos;

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  late final PosController _controller;
  final _searchController = TextEditingController();
  final _paidAmountController = TextEditingController();
  final _customerController = TextEditingController();
  final _notesController = TextEditingController();
  Timer? _searchTimer;

  final _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _controller = PosController(
      repository: SaleRepository(widget.apiClient),
    );
    if (widget.canUsePos) {
      unawaited(_controller.fetchProducts());
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _paidAmountController.dispose();
    _customerController.dispose();
    _notesController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_controller.fetchProducts(search: value)),
    );
  }

  Future<void> _onSearchSubmitted(String value) async {
    final query = value.trim();
    if (query.isEmpty) return;
    _searchTimer?.cancel();
    await _controller.fetchProducts(search: query);
    if (!mounted) return;
    final lower = query.toLowerCase();
    Product? exactMatch;
    for (final product in _controller.products) {
      final code = product.productCode.trim().toLowerCase();
      final barcodeMatches = product.barcodes.any(
        (item) => item.barcode.trim().toLowerCase() == lower,
      );
      if (barcodeMatches || code == lower) {
        exactMatch = product;
        break;
      }
    }
    if (exactMatch != null) {
      _onAddToCart(exactMatch);
      _searchController.clear();
      unawaited(_controller.fetchProducts(search: ''));
    }
  }

  void _onAddToCart(Product product) {
    final error = _controller.addToCart(product);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _confirmAndSubmit() async {
    if (!_controller.canSubmit) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Pembayaran'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total Item: ${_controller.cart.length} produk'),
              Text(
                'Total Belanja: ${_currency.format(_controller.totalAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text('Metode: ${_controller.paymentMethod.label}'),
              Text(
                'Dibayar: ${_currency.format(_controller.effectivePaidAmount)}',
              ),
              if (_controller.paymentMethod == PaymentMethod.cash)
                Text(
                  'Kembalian: ${_currency.format(_controller.changeAmount)}',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Proses Pembayaran'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final sale = await _controller.submitSale(
      customerName: _customerController.text,
      notes: _notesController.text,
    );
    if (!mounted) return;

    if (sale != null) {
      _paidAmountController.clear();
      _customerController.clear();
      _notesController.clear();
      await showSaleSummaryDialog(
        context: context,
        sale: sale,
        apiClient: widget.apiClient,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.canUsePos) {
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
                'Akses Kasir Dibatasi',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Fitur Kasir / POS hanya tersedia untuk role OWNER dan PEGAWAI.',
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
          final wide = constraints.maxWidth >= 960;
          final horizontalPadding = constraints.maxWidth < 760 ? 18.0 : 28.0;

          final catalogPanel = _ProductCatalogPanel(
            controller: _controller,
            searchController: _searchController,
            currency: _currency,
            onSearchChanged: _onSearchChanged,
            onSearchSubmitted: (value) => unawaited(_onSearchSubmitted(value)),
            onRefresh: () => unawaited(
              _controller.fetchProducts(search: _searchController.text),
            ),
            onAddToCart: _onAddToCart,
          );

          final cartPanel = _CartPaymentPanel(
            controller: _controller,
            currency: _currency,
            paidAmountController: _paidAmountController,
            customerController: _customerController,
            notesController: _notesController,
            onSubmit: _confirmAndSubmit,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  24,
                  horizontalPadding,
                  16,
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kasir / Point of Sale',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Pilih produk, atur keranjang, dan selesaikan pembayaran pelanggan.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: wide
                    ? Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          24,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 3, child: catalogPanel),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 2,
                              child: SingleChildScrollView(child: cartPanel),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          24,
                        ),
                        child: Column(
                          children: [
                            SizedBox(height: 420, child: catalogPanel),
                            const SizedBox(height: 16),
                            cartPanel,
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProductCatalogPanel extends StatelessWidget {
  const _ProductCatalogPanel({
    required this.controller,
    required this.searchController,
    required this.currency,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onRefresh,
    required this.onAddToCart,
  });

  final PosController controller;
  final TextEditingController searchController;
  final NumberFormat currency;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onRefresh;
  final ValueChanged<Product> onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  onSubmitted: onSearchSubmitted,
                  decoration: const InputDecoration(
                    hintText:
                        'Cari produk berdasarkan nama, kode, atau barcode',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Segarkan produk',
                onPressed: controller.isLoadingProducts ? null : onRefresh,
                icon: controller.isLoadingProducts
                    ? const SizedBox(
                        width: 17,
                        height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (controller.isLoadingProducts && controller.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.productsError != null && controller.products.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 32, color: AppColors.error),
            const SizedBox(height: 8),
            Text(
              controller.productsError!,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }
    if (controller.products.isEmpty) {
      return const Center(
        child: Text(
          'Produk tidak ditemukan.',
          style: TextStyle(color: AppColors.textHint, fontSize: 12),
        ),
      );
    }

    return ListView.separated(
      itemCount: controller.products.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Color(0xFFEEF1F4)),
      itemBuilder: (context, index) {
        final product = controller.products[index];
        final outOfStock = product.stock <= 0;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.productCode} · Stok: ${product.stock} ${product.baseUnit.symbol}',
                      style: TextStyle(
                        color: outOfStock
                            ? AppColors.error
                            : AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                currency.format(product.sellingPrice),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: outOfStock ? null : () => onAddToCart(product),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                child: const Text('Tambah', style: TextStyle(fontSize: 11)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CartPaymentPanel extends StatelessWidget {
  const _CartPaymentPanel({
    required this.controller,
    required this.currency,
    required this.paidAmountController,
    required this.customerController,
    required this.notesController,
    required this.onSubmit,
  });

  final PosController controller;
  final NumberFormat currency;
  final TextEditingController paidAmountController;
  final TextEditingController customerController;
  final TextEditingController notesController;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4EAF0)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Keranjang Belanja',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (controller.cart.isNotEmpty)
                TextButton(
                  onPressed:
                      controller.isSubmitting ? null : controller.clearCart,
                  child:
                      const Text('Kosongkan', style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (controller.cart.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Keranjang masih kosong. Pilih produk di sebelah kiri.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textHint, fontSize: 12),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: controller.cart.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: Color(0xFFEEF1F4)),
                itemBuilder: (context, index) {
                  final item = controller.cart[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                currency.format(item.product.sellingPrice),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Kurangi ${item.product.name}',
                          visualDensity: VisualDensity.compact,
                          icon:
                              const Icon(Icons.remove_circle_outline, size: 18),
                          onPressed: controller.isSubmitting
                              ? null
                              : () => controller.updateQuantity(
                                    item.product.id,
                                    item.quantity - 1,
                                  ),
                        ),
                        Text(
                          '${item.quantity}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tambah ${item.product.name}',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          onPressed: controller.isSubmitting
                              ? null
                              : () => controller.updateQuantity(
                                    item.product.id,
                                    item.quantity + 1,
                                  ),
                        ),
                        SizedBox(
                          width: 78,
                          child: Text(
                            currency.format(item.subtotal),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus ${item.product.name}',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 17,
                            color: AppColors.error,
                          ),
                          onPressed: controller.isSubmitting
                              ? null
                              : () =>
                                  controller.removeFromCart(item.product.id),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Belanja',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                currency.format(controller.totalAmount),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PaymentMethod.values
                .map(
                  (method) => ChoiceChip(
                    label: Text(method.label),
                    selected: controller.paymentMethod == method,
                    onSelected: controller.isSubmitting
                        ? null
                        : (_) => controller.setPaymentMethod(method),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 10),
          if (controller.paymentMethod == PaymentMethod.cash) ...[
            TextField(
              controller: paidAmountController,
              enabled: !controller.isSubmitting,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (val) =>
                  controller.setPaidAmount(double.tryParse(val.trim()) ?? 0),
              decoration: const InputDecoration(
                labelText: 'Uang Diterima (Rp)',
                hintText: 'Masukkan nominal tunai',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kembalian',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                Text(
                  currency.format(controller.changeAmount),
                  style: TextStyle(
                    color: controller.isPaymentValid
                        ? AppColors.success
                        : AppColors.textHint,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ] else
            Text(
              'Nominal pembayaran non-tunai: ${currency.format(controller.totalAmount)}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: customerController,
            enabled: !controller.isSubmitting,
            decoration: const InputDecoration(
              labelText: 'Nama Pelanggan (opsional)',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: notesController,
            enabled: !controller.isSubmitting,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              isDense: true,
            ),
          ),
          if (controller.submitError != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                controller.submitError!,
                style: const TextStyle(color: AppColors.error, fontSize: 11),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: controller.canSubmit ? onSubmit : null,
              icon: controller.isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.point_of_sale_rounded, size: 18),
              label: Text(
                controller.isSubmitting ? 'Memproses...' : 'Bayar & Simpan',
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
