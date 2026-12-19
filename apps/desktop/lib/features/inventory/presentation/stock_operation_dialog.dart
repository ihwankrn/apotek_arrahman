import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/networking/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../products/models/product.dart';
import '../application/inventory_controller.dart';

enum StockOperationMode {
  stockIn,
  stockOut,
  adjustment;

  String get title => switch (this) {
        StockOperationMode.stockIn => 'Stok Masuk',
        StockOperationMode.stockOut => 'Stok Keluar',
        StockOperationMode.adjustment => 'Stok Opname / Penyesuaian',
      };

  String get subtitle => switch (this) {
        StockOperationMode.stockIn =>
          'Catat penambahan stok barang ke inventaris.',
        StockOperationMode.stockOut =>
          'Catat pengurangan stok barang dari inventaris.',
        StockOperationMode.adjustment =>
          'Sesuaikan stok sistem dengan hasil hitung fisik.',
      };

  String get quantityLabel => switch (this) {
        StockOperationMode.stockIn => 'Jumlah Masuk',
        StockOperationMode.stockOut => 'Jumlah Keluar',
        StockOperationMode.adjustment => 'Stok Fisik Aktual',
      };

  String get confirmTitle => switch (this) {
        StockOperationMode.stockIn => 'Konfirmasi Stok Masuk',
        StockOperationMode.stockOut => 'Konfirmasi Stok Keluar',
        StockOperationMode.adjustment => 'Konfirmasi Stok Opname',
      };

  Color get accentColor => switch (this) {
        StockOperationMode.stockIn => AppColors.success,
        StockOperationMode.stockOut => AppColors.warning,
        StockOperationMode.adjustment => AppColors.primary,
      };
}

Future<String?> showStockOperationDialog({
  required BuildContext context,
  required InventoryController controller,
  required StockOperationMode mode,
  Product? initialProduct,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => StockOperationDialog(
      controller: controller,
      mode: mode,
      initialProduct: initialProduct,
    ),
  );
}

class StockOperationDialog extends StatefulWidget {
  const StockOperationDialog({
    required this.controller,
    required this.mode,
    this.initialProduct,
    super.key,
  });

  final InventoryController controller;
  final StockOperationMode mode;
  final Product? initialProduct;

  @override
  State<StockOperationDialog> createState() => _StockOperationDialogState();
}

class _StockOperationDialogState extends State<StockOperationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _productSearchController = TextEditingController();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();
  final _referenceController = TextEditingController();
  Timer? _searchTimer;

  List<Product> _products = [];
  Product? _selectedProduct;
  bool _isLoadingProducts = false;
  String? _productsError;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _selectedProduct = widget.initialProduct;
    if (widget.initialProduct != null) {
      _products = [widget.initialProduct!];
      if (widget.mode == StockOperationMode.adjustment) {
        _quantityController.text = '${widget.initialProduct!.stock}';
      }
    }
    unawaited(_loadProducts(''));
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _productSearchController.dispose();
    _quantityController.dispose();
    _reasonController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts(String query) async {
    setState(() {
      _isLoadingProducts = true;
      _productsError = null;
    });
    try {
      final fetched = await widget.controller.searchActiveProducts(query);
      if (!mounted) return;
      final merged = <Product>[...fetched];
      final selected = _selectedProduct;
      if (selected != null && merged.every((p) => p.id != selected.id)) {
        merged.insert(0, selected);
      }
      setState(() {
        _products = merged;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _productsError = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProducts = false;
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    _searchTimer?.cancel();
    _searchTimer = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_loadProducts(value)),
    );
  }

  int? get _parsedQuantity => int.tryParse(_quantityController.text.trim());

  int? get _estimatedStock {
    final product = _selectedProduct;
    final value = _parsedQuantity;
    if (product == null || value == null) return null;
    return switch (widget.mode) {
      StockOperationMode.stockIn => product.stock + value,
      StockOperationMode.stockOut => product.stock - value,
      StockOperationMode.adjustment => value,
    };
  }

  int? get _adjustmentDifference {
    final product = _selectedProduct;
    final actual = _parsedQuantity;
    if (widget.mode != StockOperationMode.adjustment ||
        product == null ||
        actual == null) {
      return null;
    }
    return actual - product.stock;
  }

  Future<void> _handleSubmit() async {
    setState(() => _submitError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final product = _selectedProduct!;
    final quantityValue = _parsedQuantity!;
    final reason = _reasonController.text.trim();
    final reference = _referenceController.text.trim();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmationDialog(
        mode: widget.mode,
        product: product,
        quantityValue: quantityValue,
        estimatedStock: _estimatedStock!,
        difference: _adjustmentDifference,
        reason: reason,
        reference: reference,
      ),
    );
    if (confirmed != true || !mounted) return;

    switch (widget.mode) {
      case StockOperationMode.stockIn:
        final movement = await widget.controller.submitStockIn(
          productId: product.id,
          quantity: quantityValue,
          reason: reason,
          reference: reference,
        );
        if (!mounted) return;
        if (movement != null) {
          Navigator.of(context).pop(
            'Stok masuk ${product.name} (+$quantityValue ${product.baseUnit.symbol}) berhasil dicatat.',
          );
          return;
        }
      case StockOperationMode.stockOut:
        final movement = await widget.controller.submitStockOut(
          productId: product.id,
          quantity: quantityValue,
          reason: reason,
          reference: reference,
        );
        if (!mounted) return;
        if (movement != null) {
          Navigator.of(context).pop(
            'Stok keluar ${product.name} (-$quantityValue ${product.baseUnit.symbol}) berhasil dicatat.',
          );
          return;
        }
      case StockOperationMode.adjustment:
        final result = await widget.controller.submitAdjustment(
          productId: product.id,
          actualStock: quantityValue,
          reason: reason,
          reference: reference,
        );
        if (!mounted) return;
        if (result != null) {
          final diffText = result.difference > 0
              ? '+${result.difference}'
              : '${result.difference}';
          Navigator.of(context).pop(
            'Stok opname ${product.name} berhasil disimpan (selisih $diffText ${product.baseUnit.symbol}).',
          );
          return;
        }
    }

    setState(() {
      _submitError = widget.controller.submitError ??
          'Gagal memproses operasi stok. Coba lagi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isSubmitting = widget.controller.isSubmitting;
        return Dialog(
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540, maxHeight: 740),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color:
                              widget.mode.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          switch (widget.mode) {
                            StockOperationMode.stockIn =>
                              Icons.add_box_outlined,
                            StockOperationMode.stockOut =>
                              Icons.indeterminate_check_box_outlined,
                            StockOperationMode.adjustment =>
                              Icons.fact_check_outlined,
                          },
                          color: widget.mode.accentColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.mode.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              widget.mode.subtitle,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_submitError != null) ...[
                              _ErrorBanner(message: _submitError!),
                              const SizedBox(height: 12),
                            ],
                            TextField(
                              controller: _productSearchController,
                              enabled: !isSubmitting,
                              onChanged: _onSearchChanged,
                              decoration: InputDecoration(
                                labelText: 'Cari Produk',
                                hintText: 'Ketik nama, kode, atau barcode',
                                prefixIcon:
                                    const Icon(Icons.search_rounded, size: 19),
                                isDense: true,
                                suffixIcon: _isLoadingProducts
                                    ? const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedProduct?.id,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Produk',
                                isDense: true,
                              ),
                              items: _products
                                  .map(
                                    (product) => DropdownMenuItem<String>(
                                      value: product.id,
                                      child: Text(
                                        '${product.name} (${product.productCode}) · Stok: ${product.stock} ${product.baseUnit.symbol}',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: isSubmitting
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      final found = _products
                                          .where((p) => p.id == value)
                                          .firstOrNull;
                                      setState(() {
                                        _selectedProduct = found;
                                        if (widget.mode ==
                                                StockOperationMode.adjustment &&
                                            found != null) {
                                          _quantityController.text =
                                              '${found.stock}';
                                        }
                                      });
                                    },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Pilih produk terlebih dahulu.';
                                }
                                return null;
                              },
                            ),
                            if (_productsError != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _productsError!,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _isLoadingProducts
                                        ? null
                                        : () => unawaited(
                                              _loadProducts(
                                                _productSearchController.text,
                                              ),
                                            ),
                                    child: const Text('Muat Ulang'),
                                  ),
                                ],
                              ),
                            ],
                            if (_selectedProduct != null) ...[
                              const SizedBox(height: 12),
                              _StockPreviewCard(
                                mode: widget.mode,
                                product: _selectedProduct!,
                                estimatedStock: _estimatedStock,
                                difference: _adjustmentDifference,
                              ),
                            ],
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _quantityController,
                              enabled: !isSubmitting,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: widget.mode.quantityLabel,
                                hintText: widget.mode ==
                                        StockOperationMode.adjustment
                                    ? 'Masukkan jumlah stok fisik'
                                    : 'Masukkan jumlah (> 0)',
                                suffixText:
                                    _selectedProduct?.baseUnit.symbol ?? '',
                                isDense: true,
                              ),
                              validator: (value) {
                                final parsed =
                                    int.tryParse((value ?? '').trim());
                                if (parsed == null) {
                                  return 'Masukkan angka yang valid.';
                                }
                                if (widget.mode ==
                                    StockOperationMode.adjustment) {
                                  if (parsed < 0) {
                                    return 'Stok fisik tidak boleh negatif.';
                                  }
                                } else {
                                  if (parsed <= 0) {
                                    return 'Jumlah harus lebih dari 0.';
                                  }
                                  if (widget.mode ==
                                          StockOperationMode.stockOut &&
                                      _selectedProduct != null &&
                                      parsed > _selectedProduct!.stock) {
                                    return 'Jumlah melebihi stok tersedia (${_selectedProduct!.stock}).';
                                  }
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _reasonController,
                              enabled: !isSubmitting,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Alasan / Catatan (opsional)',
                                hintText:
                                    'Contoh: Penerimaan barang / Stock opname harian',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _referenceController,
                              enabled: !isSubmitting,
                              decoration: const InputDecoration(
                                labelText: 'No. Referensi / Dokumen (opsional)',
                                hintText: 'Contoh: DO-2026-001 / OPN-2026-001',
                                isDense: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Batal'),
                        ),
                        ElevatedButton(
                          onPressed: isSubmitting ? null : _handleSubmit,
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.white,
                                  ),
                                )
                              : Text(
                                  widget.mode == StockOperationMode.adjustment
                                      ? 'Simpan Stok Opname'
                                      : 'Simpan ${widget.mode.title}',
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StockPreviewCard extends StatelessWidget {
  const _StockPreviewCard({
    required this.mode,
    required this.product,
    required this.estimatedStock,
    required this.difference,
  });

  final StockOperationMode mode;
  final Product product;
  final int? estimatedStock;
  final int? difference;

  @override
  Widget build(BuildContext context) {
    final unit = product.baseUnit.symbol;
    final isNegativeResult = estimatedStock != null && estimatedStock! < 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD8E2EE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${product.name} · ${product.productCode}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _PreviewMetric(
                label: 'Stok Sistem Saat Ini',
                value: '${product.stock} $unit',
                color: AppColors.textPrimary,
              ),
              if (mode == StockOperationMode.adjustment && difference != null)
                _PreviewMetric(
                  label: 'Selisih',
                  value:
                      '${difference! > 0 ? '+$difference' : '$difference'} $unit',
                  color: difference == 0
                      ? AppColors.textSecondary
                      : difference! > 0
                          ? AppColors.success
                          : AppColors.warning,
                ),
              _PreviewMetric(
                label: mode == StockOperationMode.stockOut
                    ? 'Estimasi Sisa Stok'
                    : 'Estimasi Stok Akhir',
                value: estimatedStock != null ? '$estimatedStock $unit' : '-',
                color: isNegativeResult
                    ? AppColors.error
                    : mode.accentColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ConfirmationDialog extends StatelessWidget {
  const _ConfirmationDialog({
    required this.mode,
    required this.product,
    required this.quantityValue,
    required this.estimatedStock,
    required this.difference,
    required this.reason,
    required this.reference,
  });

  final StockOperationMode mode;
  final Product product;
  final int quantityValue;
  final int estimatedStock;
  final int? difference;
  final String reason;
  final String reference;

  @override
  Widget build(BuildContext context) {
    final unit = product.baseUnit.symbol;
    return AlertDialog(
      title: Text(mode.confirmTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ConfirmRow(label: 'Produk', value: product.name),
            _ConfirmRow(
              label: 'Stok Saat Ini',
              value: '${product.stock} $unit',
            ),
            _ConfirmRow(
              label: mode.quantityLabel,
              value: '$quantityValue $unit',
            ),
            if (difference != null)
              _ConfirmRow(
                label: 'Selisih',
                value:
                    '${difference! > 0 ? '+$difference' : '$difference'} $unit',
              ),
            _ConfirmRow(
              label: 'Stok Setelahnya',
              value: '$estimatedStock $unit',
            ),
            if (reason.isNotEmpty) _ConfirmRow(label: 'Alasan', value: reason),
            if (reference.isNotEmpty)
              _ConfirmRow(label: 'Referensi', value: reference),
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
          child: const Text('Konfirmasi'),
        ),
      ],
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  const _ConfirmRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
