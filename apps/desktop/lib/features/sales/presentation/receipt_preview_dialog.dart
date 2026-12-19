import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../settings/data/settings_repository.dart';
import '../data/receipt_pdf_service.dart';
import '../models/sale.dart';

Future<void> showReceiptPreviewDialog({
  required BuildContext context,
  required Sale sale,
  ReceiptPdfService? pdfService,
  ApiClient? apiClient,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => ReceiptPreviewDialog(
      sale: sale,
      pdfService: pdfService ?? ReceiptPdfService(),
      apiClient: pdfService == null ? apiClient : null,
    ),
  );
}

class ReceiptPreviewDialog extends StatefulWidget {
  const ReceiptPreviewDialog({
    required this.sale,
    required this.pdfService,
    this.apiClient,
    super.key,
  });

  final Sale sale;
  final ReceiptPdfService pdfService;
  final ApiClient? apiClient;

  @override
  State<ReceiptPreviewDialog> createState() => _ReceiptPreviewDialogState();
}

class _ReceiptPreviewDialogState extends State<ReceiptPreviewDialog> {
  late ReceiptPdfService _pdfService;
  bool _isRoll58 = false;
  bool _isBusy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _pdfService = widget.pdfService;
    final apiClient = widget.apiClient;
    if (apiClient != null) {
      unawaited(_loadPharmacySettings(apiClient));
    }
  }

  Future<void> _loadPharmacySettings(ApiClient apiClient) async {
    try {
      final settings =
          await SettingsRepository(apiClient).fetchPharmacySettings();
      if (!mounted) return;
      setState(() {
        _pdfService = ReceiptPdfService(config: settings.toReceiptConfig());
      });
    } on ApiException {
      // Fallback to default receipt config so printing is never blocked.
    }
  }

  Future<void> _handlePrint() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      final printed = await _pdfService.printReceipt(
        widget.sale,
        isRoll58: _isRoll58,
      );
      if (!mounted) return;
      if (printed) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Permintaan cetak diteruskan ke browser untuk ${widget.sale.invoiceNumber}.',
              ),
            ),
          );
      } else {
        setState(() {
          _errorMessage = 'Dialog cetak tidak dapat dibuka.';
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal mencetak struk: $error';
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleSavePdf() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      final path = await _pdfService.saveReceiptPdf(
        widget.sale,
        isRoll58: _isRoll58,
      );
      if (!mounted) return;
      final message = kIsWeb
          ? 'Unduhan PDF dimulai: $path'
          : 'PDF struk disimpan di: $path';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message)),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal menyimpan PDF: $error';
      });
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = _pdfService.config;
    final sale = widget.sale;
    final previewWidth = _isRoll58 ? 280.0 : 340.0;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 740),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Preview Struk',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed:
                        _isBusy ? null : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Thermal 80 mm'),
                    selected: !_isRoll58,
                    onSelected: _isBusy
                        ? null
                        : (_) => setState(() => _isRoll58 = false),
                  ),
                  ChoiceChip(
                    label: const Text('Thermal 58 mm'),
                    selected: _isRoll58,
                    onSelected: _isBusy
                        ? null
                        : (_) => setState(() => _isRoll58 = true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _errorMessage!,
                    style:
                        const TextStyle(color: AppColors.error, fontSize: 11),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Flexible(
                child: Center(
                  child: SingleChildScrollView(
                    child: Container(
                      width: previewWidth,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFD8E2EE)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0F1A2B4A),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            config.pharmacyName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (config.address != null &&
                              config.address!.trim().isNotEmpty)
                            Text(
                              config.address!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          if (config.phone != null &&
                              config.phone!.trim().isNotEmpty)
                            Text(
                              'Telp: ${config.phone!}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          const Divider(height: 16),
                          _PreviewRow('No. Invoice', sale.invoiceNumber),
                          _PreviewRow(
                            'Tanggal',
                            formatReceiptDateTime(sale.createdAt),
                          ),
                          _PreviewRow('Kasir', sale.user?.fullName ?? '-'),
                          if (sale.customerName != null &&
                              sale.customerName!.trim().isNotEmpty)
                            _PreviewRow('Pelanggan', sale.customerName!),
                          const Divider(height: 16),
                          ...sale.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${item.quantity} x ${formatReceiptCurrency(item.sellingPrice)}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        formatReceiptCurrency(item.subtotal),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 16),
                          _PreviewRow(
                            'Total',
                            formatReceiptCurrency(sale.totalAmount),
                            bold: true,
                          ),
                          _PreviewRow('Metode', sale.paymentMethod.label),
                          _PreviewRow(
                            'Dibayar',
                            formatReceiptCurrency(sale.paidAmount),
                          ),
                          if (sale.paymentMethod == PaymentMethod.cash)
                            _PreviewRow(
                              'Kembalian',
                              formatReceiptCurrency(sale.changeAmount),
                              bold: true,
                            ),
                          if (sale.notes != null &&
                              sale.notes!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Catatan: ${sale.notes!}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                          const Divider(height: 16),
                          Text(
                            config.footerNote,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _handleSavePdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                    label: const Text('Simpan PDF'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isBusy ? null : _handlePrint,
                    icon: _isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(Icons.print_rounded, size: 17),
                    label: const Text('Cetak Struk'),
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

class _PreviewRow extends StatelessWidget {
  const _PreviewRow(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textPrimary,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
