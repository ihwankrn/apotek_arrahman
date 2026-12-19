import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../application/sales_history_controller.dart';
import '../data/receipt_pdf_service.dart';
import '../models/sale.dart';
import 'receipt_preview_dialog.dart';

Future<void> showSaleDetailDialog({
  required BuildContext context,
  required String saleId,
  required SalesHistoryController controller,
  ReceiptPdfService? pdfService,
  ApiClient? apiClient,
  bool canVoid = false,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => SaleDetailDialog(
      saleId: saleId,
      controller: controller,
      pdfService: pdfService,
      apiClient: apiClient,
      canVoid: canVoid,
    ),
  );
}

class SaleDetailDialog extends StatefulWidget {
  const SaleDetailDialog({
    required this.saleId,
    required this.controller,
    this.pdfService,
    this.apiClient,
    this.canVoid = false,
    super.key,
  });

  final String saleId;
  final SalesHistoryController controller;
  final ReceiptPdfService? pdfService;
  final ApiClient? apiClient;
  final bool canVoid;

  @override
  State<SaleDetailDialog> createState() => _SaleDetailDialogState();
}

class _SaleDetailDialogState extends State<SaleDetailDialog> {
  Sale? _sale;
  bool _isLoading = true;
  bool _isVoiding = false;
  String? _errorMessage;

  Future<void> _confirmVoid(Sale sale) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Batalkan Transaksi ${sale.invoiceNumber}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Status transaksi akan diubah menjadi CANCELLED dan seluruh stok produk akan dikembalikan otomatis melalui Stock Engine.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Alasan Pembatalan (opsional)',
                hintText: 'Contoh: Salah input jumlah obat',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    final reason = reasonController.text;
    reasonController.dispose();
    if (confirmed != true || !mounted) return;

    setState(() => _isVoiding = true);
    final updated = await widget.controller.voidSale(
      id: sale.id,
      reason: reason,
    );
    if (!mounted) return;
    setState(() {
      _isVoiding = false;
      if (updated != null) _sale = updated;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: updated != null ? AppColors.success : AppColors.error,
          content: Text(
            updated != null
                ? 'Transaksi ${sale.invoiceNumber} dibatalkan dan stok dikembalikan.'
                : (widget.controller.errorMessage ?? 'Gagal membatalkan transaksi.'),
          ),
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await widget.controller.fetchDetail(widget.saleId);
    if (!mounted) return;
    setState(() {
      _sale = result;
      _errorMessage = result == null ? widget.controller.errorMessage : null;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 740),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorMessage != null || _sale == null) {
      return SizedBox(
        height: 240,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 34, color: AppColors.error),
              const SizedBox(height: 10),
              Text(
                _errorMessage ?? 'Detail transaksi tidak ditemukan.',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final sale = _sale!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sale.invoiceNumber,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatReceiptDateTime(sale.createdAt)} · Kasir: ${sale.user?.fullName ?? '-'}',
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
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Wrap(
            spacing: 24,
            runSpacing: 8,
            children: [
              _InfoCol('Metode Bayar', sale.paymentMethod.label),
              _InfoCol('Total', formatReceiptCurrency(sale.totalAmount)),
              _InfoCol('Dibayar', formatReceiptCurrency(sale.paidAmount)),
              if (sale.paymentMethod == PaymentMethod.cash)
                _InfoCol('Kembalian', formatReceiptCurrency(sale.changeAmount)),
              if (sale.customerName != null)
                _InfoCol('Pelanggan', sale.customerName!),
              if (sale.notes != null) _InfoCol('Catatan', sale.notes!),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Daftar Produk',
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
              itemCount: sale.items.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: Color(0xFFEEF1F4)),
              itemBuilder: (context, index) {
                final item = sale.items[index];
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
                        child: Text(
                          '${item.quantity}x',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          formatReceiptCurrency(item.sellingPrice),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          formatReceiptCurrency(item.subtotal),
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
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 8,
          children: [
            if (widget.canVoid && sale.status == SaleStatus.completed)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                onPressed: _isVoiding ? null : () => unawaited(_confirmVoid(sale)),
                icon: const Icon(Icons.cancel_outlined, size: 17),
                label: Text(_isVoiding ? 'Membatalkan...' : 'Batalkan (Void)'),
              ),
            OutlinedButton.icon(
              onPressed: () => showReceiptPreviewDialog(
                context: context,
                sale: sale,
                pdfService: widget.pdfService,
                apiClient: widget.apiClient,
              ),
              icon: const Icon(Icons.print_rounded, size: 17),
              label: const Text('Cetak Struk'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoCol extends StatelessWidget {
  const _InfoCol(this.label, this.value);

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
