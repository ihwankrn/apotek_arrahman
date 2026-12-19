import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/receipt_config.dart';
import '../models/sale.dart';
import 'receipt_file_saver_web.dart'
    if (dart.library.io) 'receipt_file_saver_io.dart' as file_saver;

String formatReceiptCurrency(double amount) {
  return NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(amount);
}

String formatReceiptDateTime(DateTime dateTime) {
  return DateFormat('dd/MM/yyyy HH:mm').format(dateTime);
}

class ReceiptPdfService {
  ReceiptPdfService({
    this.config = const ReceiptConfig(),
    Future<bool> Function(
      Future<Uint8List> Function(PdfPageFormat) onLayout,
      String name,
    )? printHandler,
    Future<String> Function(Uint8List bytes, String fileName)? saveHandler,
    Future<dynamic> Function()? directoryProvider,
  })  : _printHandler = printHandler,
        _saveHandler = saveHandler,
        _directoryProvider = directoryProvider;

  final ReceiptConfig config;
  final Future<bool> Function(
    Future<Uint8List> Function(PdfPageFormat) onLayout,
    String name,
  )? _printHandler;
  final Future<String> Function(Uint8List bytes, String fileName)? _saveHandler;
  final Future<dynamic> Function()? _directoryProvider;

  Future<Uint8List> buildReceiptPdf(
    Sale sale, {
    bool isRoll58 = false,
  }) async {
    final doc = pw.Document();
    final pageFormat = isRoll58
        ? const PdfPageFormat(58 * PdfPageFormat.mm, double.infinity, marginAll: 5 * PdfPageFormat.mm)
        : PdfPageFormat.roll80;
    final fontSize = isRoll58 ? 8.0 : 9.0;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(8),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                config.pharmacyName,
                style: pw.TextStyle(
                  fontSize: fontSize + 3,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            if (config.address != null && config.address!.trim().isNotEmpty)
              pw.Center(
                child: pw.Text(
                  config.address!,
                  style: pw.TextStyle(fontSize: fontSize - 1),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            if (config.phone != null && config.phone!.trim().isNotEmpty)
              pw.Center(
                child: pw.Text(
                  'Telp: ${config.phone!}',
                  style: pw.TextStyle(fontSize: fontSize - 1),
                ),
              ),
            pw.SizedBox(height: 6),
            pw.Divider(thickness: 0.6),
            _pdfMetaRow('No. Invoice', sale.invoiceNumber, fontSize),
            _pdfMetaRow(
                'Tanggal', formatReceiptDateTime(sale.createdAt), fontSize),
            _pdfMetaRow('Kasir', sale.user?.fullName ?? '-', fontSize),
            if (sale.customerName != null &&
                sale.customerName!.trim().isNotEmpty)
              _pdfMetaRow('Pelanggan', sale.customerName!, fontSize),
            pw.Divider(thickness: 0.6),
            ...sale.items.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      item.productName,
                      style: pw.TextStyle(
                        fontSize: fontSize,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          '${item.quantity} x ${formatReceiptCurrency(item.sellingPrice)}',
                          style: pw.TextStyle(fontSize: fontSize - 0.5),
                        ),
                        pw.Text(
                          formatReceiptCurrency(item.subtotal),
                          style: pw.TextStyle(
                            fontSize: fontSize,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            pw.Divider(thickness: 0.6),
            _pdfAmountRow(
              'Total',
              formatReceiptCurrency(sale.totalAmount),
              fontSize + 0.5,
              bold: true,
            ),
            _pdfAmountRow('Metode', sale.paymentMethod.label, fontSize),
            _pdfAmountRow(
              'Dibayar',
              formatReceiptCurrency(sale.paidAmount),
              fontSize,
            ),
            if (sale.paymentMethod == PaymentMethod.cash)
              _pdfAmountRow(
                'Kembalian',
                formatReceiptCurrency(sale.changeAmount),
                fontSize,
                bold: true,
              ),
            if (sale.notes != null && sale.notes!.trim().isNotEmpty) ...[
              pw.SizedBox(height: 4),
              pw.Text(
                'Catatan: ${sale.notes!}',
                style: pw.TextStyle(fontSize: fontSize - 0.5),
              ),
            ],
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 0.6),
            pw.Center(
              child: pw.Text(
                config.footerNote,
                style: pw.TextStyle(fontSize: fontSize - 0.5),
                textAlign: pw.TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  Future<bool> printReceipt(
    Sale sale, {
    bool isRoll58 = false,
  }) async {
    final name = 'Struk_${sale.invoiceNumber}';
    Future<Uint8List> onLayout(PdfPageFormat _) =>
        buildReceiptPdf(sale, isRoll58: isRoll58);

    final printHandler = _printHandler;
    if (printHandler != null) {
      return printHandler(onLayout, name);
    }
    return Printing.layoutPdf(onLayout: onLayout, name: name);
  }

  Future<String> saveReceiptPdf(
    Sale sale, {
    bool isRoll58 = false,
  }) async {
    final bytes = await buildReceiptPdf(sale, isRoll58: isRoll58);
    final safeInvoice =
        sale.invoiceNumber.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'struk_$safeInvoice.pdf';
    final saveHandler = _saveHandler;
    if (saveHandler != null) {
      return saveHandler(bytes, fileName);
    }
    return file_saver.saveReceiptPdfBytes(
      bytes,
      fileName,
      directoryProvider: _directoryProvider == null
          ? null
          : () async => await _directoryProvider!(),
    );
  }

  pw.Widget _pdfMetaRow(String label, String value, double fontSize) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontSize: fontSize - 0.5)),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: fontSize - 0.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfAmountRow(
    String label,
    String value,
    double fontSize, {
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
