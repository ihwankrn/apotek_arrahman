import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/networking/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/models/product.dart';
import '../../suppliers/models/supplier.dart';
import '../application/purchase_controller.dart';
import '../models/purchase.dart';
import 'purchase_widgets.dart';

class PurchaseItemDraft {
  PurchaseItemDraft({
    required this.product,
    required this.quantity,
    required this.purchasePrice,
  });

  final Product product;
  int quantity;
  double purchasePrice;

  double get subtotal => quantity * purchasePrice;
}

Future<Purchase?> showCreatePurchaseDialog({
  required BuildContext context,
  required PurchaseController controller,
}) {
  return showDialog<Purchase>(
    context: context,
    barrierDismissible: false,
    builder: (context) => CreatePurchaseDialog(controller: controller),
  );
}

class CreatePurchaseDialog extends StatefulWidget {
  const CreatePurchaseDialog({required this.controller, super.key});

  final PurchaseController controller;

  @override
  State<CreatePurchaseDialog> createState() => _CreatePurchaseDialogState();
}

class _CreatePurchaseDialogState extends State<CreatePurchaseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _poNumberController = TextEditingController();
  final _notesController = TextEditingController();

  final _productSearchController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _priceController = TextEditingController();
  Timer? _searchTimer;

  Supplier? _selectedSupplier;
  final List<PurchaseItemDraft> _items = [];

  List<Product> _availableProducts = [];
  Product? _selectedProduct;

  String? _submitError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.controller.loadSuppliers());
      unawaited(_searchProducts(''));
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _poNumberController.dispose();
    _notesController.dispose();
    _productSearchController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _searchProducts(String query) async {
    try {
      final fetched = await widget.controller.searchProducts(query);
      if (!mounted) return;
      setState(() => _availableProducts = fetched);
    } on ApiException {
      // Handled silently
    }
  }

  void _addItem() {
    final product = _selectedProduct;
    if (product == null) return;

    final qty = int.tryParse(_quantityController.text.trim()) ?? 0;
    final price = double.tryParse(_priceController.text.trim().replaceAll(',', '.')) ?? -1;

    if (qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jumlah barang harus lebih dari 0.')),
      );
      return;
    }
    if (price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harga beli harus non-negatif.')),
      );
      return;
    }

    setState(() {
      final existingIndex = _items.indexWhere((i) => i.product.id == product.id);
      if (existingIndex >= 0) {
        _items[existingIndex].quantity += qty;
        _items[existingIndex].purchasePrice = price;
      } else {
        _items.add(
          PurchaseItemDraft(
            product: product,
            quantity: qty,
            purchasePrice: price,
          ),
        );
      }
      _selectedProduct = null;
      _quantityController.text = '1';
      _priceController.clear();
      _productSearchController.clear();
    });
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index));
  }

  double get _estimatedGrandTotal =>
      _items.fold<double>(0, (sum, item) => sum + item.subtotal);

  Future<void> _handleSubmit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedSupplier == null) {
      setState(() => _submitError = 'Pilih supplier terlebih dahulu.');
      return;
    }
    if (_items.isEmpty) {
      setState(() => _submitError = 'Tambahkan minimal satu barang ke daftar pesanan.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Pembuatan Pembelian'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Supplier: ${_selectedSupplier!.name}'),
              Text('Total Produk: ${_items.length} item'),
              Text(
                'Estimasi Biaya: ${currencyFormat.format(_estimatedGrandTotal)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pesanan akan dibuat dengan status DRAFT dan belum menambah stok barang.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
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
            child: const Text('Buat Pembelian'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final created = await widget.controller.createPurchase(
      purchaseNumber: _poNumberController.text.trim().isEmpty
          ? null
          : _poNumberController.text.trim(),
      supplierId: _selectedSupplier!.id,
      notes: _notesController.text.trim(),
      items: _items
          .map(
            (i) => {
              'productId': i.product.id,
              'quantity': i.quantity,
              'purchasePrice': i.purchasePrice,
            },
          )
          .toList(),
    );

    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
    } else {
      setState(() {
        _submitError = widget.controller.submitError ?? 'Gagal membuat pesanan pembelian.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isSubmitting = widget.controller.isSubmitting;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860, maxHeight: 820),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.add_shopping_cart_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Buat Pesanan Pembelian',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const Text(
                                'Catat pesanan barang dari supplier. Status awal berupa Draft.',
                                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_submitError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, size: 18, color: AppColors.error),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _submitError!,
                                style: const TextStyle(color: AppColors.error, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<int>(
                            initialValue: _selectedSupplier?.id,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pemasok / Supplier *',
                              isDense: true,
                            ),
                            items: widget.controller.suppliers
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s.id,
                                    child: Text(s.name, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                                .toList(),
                            onChanged: isSubmitting
                                ? null
                                : (id) {
                                    setState(() {
                                      _selectedSupplier = widget.controller.suppliers
                                          .where((s) => s.id == id)
                                          .firstOrNull;
                                    });
                                  },
                            validator: (val) => val == null ? 'Pilih supplier' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _poNumberController,
                            enabled: !isSubmitting,
                            decoration: const InputDecoration(
                              labelText: 'Nomor PO (Opsional)',
                              hintText: 'Otomatis dibuat jika kosong',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _notesController,
                      enabled: !isSubmitting,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (Opsional)',
                        hintText: 'Contoh: Rencana restock akhir bulan',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD8E2EE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tambah Barang ke Pesanan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedProduct?.id,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Pilih Produk',
                                    isDense: true,
                                  ),
                                  items: _availableProducts
                                      .map(
                                        (p) => DropdownMenuItem(
                                          value: p.id,
                                          child: Text(
                                            '${p.name} (${p.productCode})',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: isSubmitting
                                      ? null
                                      : (id) {
                                          final found = _availableProducts
                                              .where((p) => p.id == id)
                                              .firstOrNull;
                                          setState(() {
                                            _selectedProduct = found;
                                            if (found != null) {
                                              _priceController.text =
                                                  found.purchasePrice.toStringAsFixed(0);
                                            }
                                          });
                                        },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _quantityController,
                                  enabled: !isSubmitting,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  decoration: InputDecoration(
                                    labelText: 'Jumlah',
                                    isDense: true,
                                    suffixText: _selectedProduct?.baseUnit.symbol ?? '',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: _priceController,
                                  enabled: !isSubmitting,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Harga Beli (Rp)',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: isSubmitting || _selectedProduct == null
                                    ? null
                                    : _addItem,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                ),
                                child: const Text('Tambah'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE4EAF0)),
                        ),
                        child: _items.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada barang di daftar pesanan.',
                                  style: TextStyle(color: AppColors.textHint, fontSize: 12),
                                ),
                              )
                            : ListView.separated(
                                itemCount: _items.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1, color: Color(0xFFEEF1F4)),
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            '${item.product.name} (${item.product.productCode})',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            '${item.quantity} ${item.product.baseUnit.symbol}',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            currencyFormat.format(item.purchasePrice),
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            currencyFormat.format(item.subtotal),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Hapus barang',
                                          icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                                          onPressed: isSubmitting ? null : () => _removeItem(index),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Estimasi: ${currencyFormat.format(_estimatedGrandTotal)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
                              child: const Text('Batal'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: isSubmitting ? null : _handleSubmit,
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.white),
                                    )
                                  : const Text('Simpan Pembelian'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
