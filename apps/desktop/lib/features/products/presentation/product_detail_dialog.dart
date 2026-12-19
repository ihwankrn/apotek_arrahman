import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../models/product.dart';

Future<void> showProductDetailDialog({
  required BuildContext context,
  required Product product,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => ProductDetailDialog(product: product),
  );
}

class ProductDetailDialog extends StatelessWidget {
  const ProductDetailDialog({required this.product, super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700, maxHeight: 760),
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
                      'Detail Produk',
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
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              product.name,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _StatusBadge(isActive: product.isActive),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        product.productCode,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _DetailGrid(
                        entries: [
                          _DetailEntry('Kategori', product.category.name),
                          _DetailEntry(
                            'Satuan dasar',
                            '${product.baseUnit.name} (${product.baseUnit.symbol})',
                          ),
                          _DetailEntry(
                            'Supplier',
                            product.supplier?.name ?? '-',
                          ),
                          _DetailEntry('Merek', product.brand ?? '-'),
                          _DetailEntry(
                            'Harga beli',
                            money.format(product.purchasePrice),
                          ),
                          _DetailEntry(
                            'Harga jual',
                            money.format(product.sellingPrice),
                          ),
                          _DetailEntry(
                            'Stok',
                            '${product.stock} ${product.baseUnit.symbol}',
                          ),
                          _DetailEntry(
                            'Minimum stok',
                            '${product.minimumStock} ${product.baseUnit.symbol}',
                          ),
                          _DetailEntry(
                            'Jenis obat',
                            product.medicineType ?? '-',
                          ),
                          _DetailEntry(
                            'Resep dokter',
                            product.requiresPrescription ? 'Ya' : 'Tidak',
                          ),
                        ],
                      ),
                      if (product.description != null) ...[
                        const SizedBox(height: 18),
                        _Section(
                          title: 'Deskripsi',
                          child: Text(
                            product.description!,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      if (product.barcodes.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _Section(
                          title: 'Barcode',
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: product.barcodes
                                .map(
                                  (item) => Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(item.barcode),
                                  ),
                                )
                                .toList(growable: false),
                          ),
                        ),
                      ],
                      if (product.productUnits.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _Section(
                          title: 'Satuan penjualan lainnya',
                          child: Column(
                            children: product.productUnits
                                .map(
                                  (item) => ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      '${item.unit.name} (${item.unit.symbol})',
                                    ),
                                    subtitle: Text(
                                      'Faktor konversi ${item.conversionFactor}'
                                      '${item.isDefault ? ' · Default' : ''}',
                                    ),
                                    trailing: Text(
                                      money.format(item.sellingPrice),
                                      style: const TextStyle(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                          ),
                        ),
                      ],
                      if (product.stock <= product.minimumStock) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Stok menyentuh atau berada di bawah minimum '
                            '(${product.minimumStock} ${product.baseUnit.symbol}).',
                            style: const TextStyle(
                              color: AppColors.warning,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailGrid extends StatelessWidget {
  const _DetailGrid({required this.entries});

  final List<_DetailEntry> entries;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 480 ? 1 : 2;
        return Wrap(
          spacing: 20,
          runSpacing: 16,
          children: entries
              .map(
                (entry) => SizedBox(
                  width: (constraints.maxWidth - (columns == 2 ? 20 : 0)) /
                      columns,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.label,
                        style: const TextStyle(
                          color: AppColors.textHint,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        entry.value,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _DetailEntry {
  const _DetailEntry(this.label, this.value);

  final String label;
  final String value;
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.success : AppColors.textHint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'Aktif' : 'Nonaktif',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
