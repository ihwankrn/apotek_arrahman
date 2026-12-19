import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../products/models/product.dart';
import '../application/stock_movement_controller.dart';
import '../data/stock_repository.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';
import 'stock_widgets.dart';

Future<void> showProductMovementDialog({
  required BuildContext context,
  required Product product,
  required StockRepository stockRepository,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => ProductMovementDialog(
      product: product,
      stockRepository: stockRepository,
    ),
  );
}

class ProductMovementDialog extends StatefulWidget {
  const ProductMovementDialog({
    required this.product,
    required this.stockRepository,
    super.key,
  });

  final Product product;
  final StockRepository stockRepository;

  @override
  State<ProductMovementDialog> createState() => _ProductMovementDialogState();
}

class _ProductMovementDialogState extends State<ProductMovementDialog> {
  late final StockMovementController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StockMovementController(
      repository: widget.stockRepository,
      productId: widget.product.id,
      limit: 10,
    );
    unawaited(_controller.fetch());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = InventoryItem(widget.product);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 740),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riwayat Mutasi Produk',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.product.name} · ${widget.product.productCode}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDCE5EF)),
                  ),
                  child: Wrap(
                    spacing: 24,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _InfoMetric(
                        label: 'Kategori',
                        value: widget.product.category.name,
                      ),
                      _InfoMetric(
                        label: 'Satuan Dasar',
                        value:
                            '${widget.product.baseUnit.name} (${widget.product.baseUnit.symbol})',
                      ),
                      _InfoMetric(
                        label: 'Stok Saat Ini',
                        value:
                            '${widget.product.stock} ${widget.product.baseUnit.symbol}',
                      ),
                      _InfoMetric(
                        label: 'Stok Minimum',
                        value:
                            '${widget.product.minimumStock} ${widget.product.baseUnit.symbol}',
                      ),
                      StockStatusBadge(status: item.stockStatus),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<StockMovementType?>(
                        initialValue: _controller.typeFilter,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Mutasi',
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<StockMovementType?>(
                            value: null,
                            child: Text('Semua jenis'),
                          ),
                          ...StockMovementType.values.map(
                            (type) => DropdownMenuItem<StockMovementType?>(
                              value: type,
                              child: Text(type.label),
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            unawaited(_controller.setTypeFilter(value)),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Segarkan',
                      onPressed: _controller.isLoading
                          ? null
                          : () => unawaited(
                                _controller.fetch(page: _controller.page),
                              ),
                      icon: _controller.isLoading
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
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${_controller.page} / ${_controller.totalPages}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Halaman sebelumnya',
                      onPressed: _controller.page > 1 && !_controller.isLoading
                          ? () => unawaited(
                                _controller.changePage(_controller.page - 1),
                              )
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    IconButton(
                      tooltip: 'Halaman berikutnya',
                      onPressed: _controller.page < _controller.totalPages &&
                              !_controller.isLoading
                          ? () => unawaited(
                                _controller.changePage(_controller.page + 1),
                              )
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading && _controller.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.errorMessage != null && _controller.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 32, color: AppColors.error),
            const SizedBox(height: 10),
            Text(
              _controller.errorMessage!,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => unawaited(_controller.fetch(page: 1)),
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }
    if (_controller.items.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_rounded, size: 36, color: AppColors.textHint),
            SizedBox(height: 8),
            Text(
              'Belum ada riwayat mutasi untuk produk ini',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: _controller.items.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Color(0xFFEEF1F4)),
      itemBuilder: (context, index) {
        final movement = _controller.items[index];
        final unit = movement.product.baseUnitSymbol.isNotEmpty
            ? movement.product.baseUnitSymbol
            : widget.product.baseUnit.symbol;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MovementTypeBadge(type: movement.type),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Jumlah: ${movement.quantity} $unit',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Stok: ${movement.stockBefore} → ${movement.stockAfter} $unit',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    if (movement.reason != null ||
                        movement.reference != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (movement.reason != null) movement.reason!,
                          if (movement.reference != null)
                            'Ref: ${movement.reference!}',
                        ].join(' · '),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMovementDateTime(movement.createdAt),
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 10,
                    ),
                  ),
                  if (movement.user != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      movement.user!.fullName,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoMetric extends StatelessWidget {
  const _InfoMetric({required this.label, required this.value});

  final String label;
  final String value;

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
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
