import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../application/purchase_controller.dart';
import '../models/purchase.dart';
import 'purchase_widgets.dart';

Future<void> showPurchaseDetailDialog({
  required BuildContext context,
  required String purchaseId,
  required PurchaseController controller,
  required bool canManage,
  VoidCallback? onActionSuccess,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => PurchaseDetailDialog(
      purchaseId: purchaseId,
      controller: controller,
      canManage: canManage,
      onActionSuccess: onActionSuccess,
    ),
  );
}

class PurchaseDetailDialog extends StatefulWidget {
  const PurchaseDetailDialog({
    required this.purchaseId,
    required this.controller,
    required this.canManage,
    this.onActionSuccess,
    super.key,
  });

  final String purchaseId;
  final PurchaseController controller;
  final bool canManage;
  final VoidCallback? onActionSuccess;

  @override
  State<PurchaseDetailDialog> createState() => _PurchaseDetailDialogState();
}

class _PurchaseDetailDialogState extends State<PurchaseDetailDialog> {
  Purchase? _purchase;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDetail());
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await widget.controller.fetchDetail(widget.purchaseId);
    if (!mounted) return;
    setState(() {
      _purchase = result;
      _errorMessage = result == null ? widget.controller.errorMessage : null;
      _isLoading = false;
    });
  }

  Future<void> _receivePurchase() async {
    final purchase = _purchase;
    if (purchase == null) return;

    final totalItems = purchase.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Penerimaan Pembelian'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Anda akan menerima pesanan ${purchase.purchaseNumber}.',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text('Supplier: ${purchase.supplier?.name ?? '-'}'),
              Text('Total Produk: ${purchase.items.length} item ($totalItems unit)'),
              Text('Total Biaya: ${currencyFormat.format(purchase.totalAmount)}'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 18, color: AppColors.info),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Konfirmasi penerimaan ini akan menambah stok di inventaris secara otomatis.',
                        style: TextStyle(fontSize: 11, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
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
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, Terima Barang'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final received = await widget.controller.receivePurchase(purchase.id);
    if (!mounted) return;

    if (received != null) {
      setState(() => _purchase = received);
      widget.onActionSuccess?.call();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Pembelian ${purchase.purchaseNumber} berhasil diterima dan stok telah bertambah.',
            ),
          ),
        );
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(widget.controller.submitError ?? 'Gagal menerima pembelian.'),
          ),
        );
    }
  }

  Future<void> _cancelPurchase() async {
    final purchase = _purchase;
    if (purchase == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Pembatalan Pembelian'),
        content: Text(
          'Batalkan pesanan ${purchase.purchaseNumber}? Tindakan ini tidak dapat dibatalkan dan tidak mengubah stok barang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final cancelled = await widget.controller.cancelPurchase(purchase.id);
    if (!mounted) return;

    if (cancelled != null) {
      setState(() => _purchase = cancelled);
      widget.onActionSuccess?.call();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Pembelian ${purchase.purchaseNumber} telah dibatalkan.'),
          ),
        );
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(widget.controller.submitError ?? 'Gagal membatalkan pembelian.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 760),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const SizedBox(
        height: 260,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null || _purchase == null) {
      return SizedBox(
        height: 260,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.error),
              const SizedBox(height: 10),
              Text(
                _errorMessage ?? 'Data pembelian tidak ditemukan.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _loadDetail,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final p = _purchase!;
    final isDraft = p.status == PurchaseStatus.draft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        p.purchaseNumber,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(width: 10),
                      PurchaseStatusBadge(status: p.status),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Dibuat pada ${formatPurchaseDateTime(p.createdAt)} oleh ${p.createdBy?.fullName ?? p.createdById}',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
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
            runSpacing: 8,
            children: [
              _InfoItem(label: 'Supplier', value: p.supplier?.name ?? '-'),
              if (p.supplier?.phone != null)
                _InfoItem(label: 'Telepon', value: p.supplier!.phone!),
              _InfoItem(
                label: 'Total Biaya',
                value: currencyFormat.format(p.totalAmount),
                highlight: true,
              ),
              if (p.receivedAt != null)
                _InfoItem(
                  label: 'Diterima Pada',
                  value: '${formatPurchaseDateTime(p.receivedAt!)} (${p.receivedBy?.fullName ?? '-'})',
                ),
              if (p.notes != null && p.notes!.isNotEmpty)
                _InfoItem(label: 'Catatan', value: p.notes!),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Daftar Barang',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE4EAF0)),
            ),
            child: ListView.separated(
              itemCount: p.items.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFFEEF1F4)),
              itemBuilder: (context, index) {
                final item = p.items[index];
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              item.productCode,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textHint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          '${item.quantity} ${item.product?.baseUnitSymbol ?? ''}',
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
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.canManage && isDraft) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: widget.controller.isSubmitting ? null : _cancelPurchase,
                icon: const Icon(Icons.cancel_outlined, size: 16),
                label: const Text('Batalkan Pesanan'),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
                onPressed: widget.controller.isSubmitting ? null : _receivePurchase,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                label: const Text('Terima Barang'),
              ),
            ],
            const SizedBox(width: 10),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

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
            color: highlight ? AppColors.primary : AppColors.textPrimary,
            fontSize: 12,
            fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
