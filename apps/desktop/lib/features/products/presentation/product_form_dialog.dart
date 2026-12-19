import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../categories/models/category.dart';
import '../../suppliers/models/supplier.dart';
import '../../units/models/unit.dart';
import '../application/product_controller.dart';
import '../models/product.dart';

class ProductFormResult {
  const ProductFormResult({
    required this.categoryId,
    required this.baseUnitId,
    required this.supplierId,
    required this.name,
    required this.productCode,
    required this.brand,
    required this.description,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.minimumStock,
    required this.stock,
    required this.medicineType,
    required this.requiresPrescription,
    required this.barcodes,
  });

  final int categoryId;
  final int baseUnitId;
  final int? supplierId;
  final String name;
  final String productCode;
  final String? brand;
  final String? description;
  final double purchasePrice;
  final double sellingPrice;
  final int minimumStock;
  final int stock;
  final String? medicineType;
  final bool requiresPrescription;
  final List<String> barcodes;
}

Future<ProductFormResult?> showProductFormDialog({
  required BuildContext context,
  required ProductController controller,
  Product? product,
}) {
  return showDialog<ProductFormResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => ProductFormDialog(
      controller: controller,
      product: product,
    ),
  );
}

class ProductFormDialog extends StatefulWidget {
  const ProductFormDialog({
    required this.controller,
    this.product,
    super.key,
  });

  final ProductController controller;
  final Product? product;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _brandController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _minimumStockController;
  late final TextEditingController _stockController;
  late final TextEditingController _medicineTypeController;
  late final TextEditingController _barcodesController;
  int? _categoryId;
  int? _baseUnitId;
  int? _supplierId;
  late bool _requiresPrescription;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name);
    _codeController = TextEditingController(text: product?.productCode);
    _brandController = TextEditingController(text: product?.brand);
    _descriptionController = TextEditingController(text: product?.description);
    _purchasePriceController = TextEditingController(
      text: product?.purchasePrice.toString() ?? '',
    );
    _sellingPriceController = TextEditingController(
      text: product?.sellingPrice.toString() ?? '',
    );
    _minimumStockController = TextEditingController(
      text: product?.minimumStock.toString() ?? '0',
    );
    _stockController = TextEditingController(
      text: product?.stock.toString() ?? '0',
    );
    _medicineTypeController =
        TextEditingController(text: product?.medicineType);
    _barcodesController = TextEditingController(
      text: product?.barcodes.map((item) => item.barcode).join('\n'),
    );
    _categoryId = product?.category.id;
    _baseUnitId = product?.baseUnit.id;
    _supplierId = product?.supplier?.id;
    _requiresPrescription = product?.requiresPrescription ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.controller.loadOptions());
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _brandController.dispose();
    _descriptionController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _minimumStockController.dispose();
    _stockController.dispose();
    _medicineTypeController.dispose();
    _barcodesController.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  double? _price(TextEditingController controller) =>
      double.tryParse(controller.text.trim().replaceAll(',', '.'));

  int? _integer(TextEditingController controller) =>
      int.tryParse(controller.text.trim());

  List<String> _barcodes() => _barcodesController.text
      .split(RegExp(r'[\r\n]+'))
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList(growable: false);

  String? _validatePrice(String? value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || parsed < 0) {
      return 'Masukkan angka nol atau lebih.';
    }
    return null;
  }

  String? _validateInteger(String? value) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < 0) {
      return 'Masukkan bilangan bulat nol atau lebih.';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null || _baseUnitId == null) return;
    final barcodes = _barcodes();
    final rawCodes = _barcodesController.text
        .split(RegExp(r'[\r\n]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList(growable: false);
    if (rawCodes.length != barcodes.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Barcode tidak boleh duplikat.')),
      );
      return;
    }
    Navigator.of(context).pop(
      ProductFormResult(
        categoryId: _categoryId!,
        baseUnitId: _baseUnitId!,
        supplierId: _supplierId,
        name: _nameController.text.trim(),
        productCode: _codeController.text.trim(),
        brand: _optional(_brandController),
        description: _optional(_descriptionController),
        purchasePrice: _price(_purchasePriceController)!,
        sellingPrice: _price(_sellingPriceController)!,
        minimumStock: _integer(_minimumStockController)!,
        stock: _integer(_stockController)!,
        medicineType: _optional(_medicineTypeController),
        requiresPrescription: _requiresPrescription,
        barcodes: barcodes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => _buildDialog(context),
    );
  }

  Widget _buildDialog(BuildContext context) {
    final product = widget.product;
    final options = widget.controller.options;
    final categories = options?.categories
            .where((item) => item.isActive || item.id == _categoryId)
            .toList(growable: false) ??
        const <Category>[];
    final units = options?.units
            .where((item) => item.isActive || item.id == _baseUnitId)
            .toList(growable: false) ??
        const <Unit>[];
    final suppliers = options?.suppliers
            .where((item) => item.isActive || item.id == _supplierId)
            .toList(growable: false) ??
        const <Supplier>[];

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product == null ? 'Tambah Produk' : 'Edit Produk',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Lengkapi identitas, harga, satuan, dan stok produk.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 16),
              if (widget.controller.isLoadingOptions)
                const LinearProgressIndicator(),
              if (widget.controller.optionsError != null)
                _OptionsError(
                  message: widget.controller.optionsError!,
                  onRetry: () => widget.controller.loadOptions(retry: true),
                ),
              if (options != null && (categories.isEmpty || units.isEmpty))
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Kategori aktif dan satuan aktif diperlukan sebelum produk dapat disimpan.',
                    style: TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),
              Flexible(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _DropdownRow(
                          children: [
                            DropdownButtonFormField<int>(
                              initialValue: _categoryId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Kategori *',
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              items: categories
                                  .map(
                                    (category) => DropdownMenuItem(
                                      value: category.id,
                                      child: Text(
                                        category.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: categories.isEmpty
                                  ? null
                                  : (value) =>
                                      setState(() => _categoryId = value),
                              validator: (value) => value == null
                                  ? 'Kategori wajib dipilih.'
                                  : null,
                            ),
                            DropdownButtonFormField<int>(
                              initialValue: _baseUnitId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Satuan dasar *',
                                prefixIcon: Icon(Icons.straighten_rounded),
                              ),
                              items: units
                                  .map(
                                    (unit) => DropdownMenuItem(
                                      value: unit.id,
                                      child: Text(
                                        '${unit.name} (${unit.symbol})',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: units.isEmpty
                                  ? null
                                  : (value) =>
                                      setState(() => _baseUnitId = value),
                              validator: (value) => value == null
                                  ? 'Satuan dasar wajib dipilih.'
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<int?>(
                          initialValue: _supplierId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Supplier (opsional)',
                            prefixIcon: Icon(Icons.local_shipping_outlined),
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Tanpa supplier'),
                            ),
                            ...suppliers.map(
                              (supplier) => DropdownMenuItem<int?>(
                                value: supplier.id,
                                child: Text(
                                  supplier.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => _supplierId = value),
                        ),
                        const SizedBox(height: 14),
                        _DropdownRow(
                          children: [
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Nama produk *',
                                prefixIcon: Icon(Icons.medication_outlined),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                      ? 'Nama produk wajib diisi.'
                                      : null,
                            ),
                            TextFormField(
                              controller: _codeController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Kode produk *',
                                prefixIcon: Icon(Icons.qr_code_rounded),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                      ? 'Kode produk wajib diisi.'
                                      : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _brandController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Merek (opsional)',
                            prefixIcon: Icon(Icons.sell_outlined),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DropdownRow(
                          children: [
                            TextFormField(
                              controller: _purchasePriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Harga beli *',
                                prefixText: 'Rp ',
                              ),
                              validator: _validatePrice,
                            ),
                            TextFormField(
                              controller: _sellingPriceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Harga jual *',
                                prefixText: 'Rp ',
                              ),
                              validator: _validatePrice,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _DropdownRow(
                          children: [
                            TextFormField(
                              controller: _minimumStockController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Minimum stok',
                              ),
                              validator: _validateInteger,
                            ),
                            TextFormField(
                              controller: _stockController,
                              enabled: product == null,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: product == null
                                    ? 'Stok awal'
                                    : 'Stok saat ini',
                                helperText: product == null
                                    ? null
                                    : 'Stok tidak dapat diubah lewat API produk.',
                              ),
                              validator: _validateInteger,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _medicineTypeController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Jenis obat (opsional)',
                            hintText: 'Nilai string sesuai klasifikasi apotek',
                          ),
                        ),
                        const SizedBox(height: 8),
                        CheckboxListTile(
                          value: _requiresPrescription,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('Memerlukan resep dokter'),
                          onChanged: (value) => setState(
                            () => _requiresPrescription = value ?? false,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _barcodesController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Barcode (opsional)',
                            hintText: 'Satu barcode per baris',
                            alignLabelWithHint: true,
                            prefixIcon: Icon(Icons.qr_code_scanner_rounded),
                          ),
                        ),
                        if (widget.controller.optionsError != null)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Text(
                              'Perbaiki koneksi pilihan sebelum menyimpan.',
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: widget.controller.isLoadingOptions ||
                            widget.controller.optionsError != null ||
                            categories.isEmpty ||
                            units.isEmpty
                        ? null
                        : _submit,
                    child: Text(
                      product == null ? 'Tambah Produk' : 'Simpan Perubahan',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownRow extends StatelessWidget {
  const _DropdownRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 560) {
          return Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                children[index],
                if (index != children.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        }
        return Row(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const SizedBox(width: 12),
              Expanded(child: children[index]),
            ],
          ],
        );
      },
    );
  }
}

class _OptionsError extends StatelessWidget {
  const _OptionsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
