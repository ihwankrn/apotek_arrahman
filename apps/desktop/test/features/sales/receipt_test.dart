import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

import 'package:apotek_desktop/features/sales/data/receipt_pdf_service.dart';
import 'package:apotek_desktop/features/sales/data/receipt_file_saver_web.dart'
    as web_saver;
import 'package:apotek_desktop/features/sales/models/sale.dart';
import 'package:apotek_desktop/features/sales/presentation/receipt_preview_dialog.dart';

void main() {
  test(
      'formatReceiptCurrency and formatReceiptDateTime format Indonesian values',
      () {
    expect(formatReceiptCurrency(14000), 'Rp 14.000');
    expect(formatReceiptCurrency(0), 'Rp 0');
    expect(
      formatReceiptDateTime(DateTime(2026, 12, 2, 14, 30)),
      '02/12/2026 14:30',
    );
  });

  test(
      'ReceiptPdfService builds PDF bytes and saves PDF file without network calls',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('apotek_receipt_');
    addTearDown(() => tempDir.delete(recursive: true));

    final service = ReceiptPdfService(
      directoryProvider: () async => tempDir,
      printHandler: (onLayout, name) async {
        final bytes = await onLayout(PdfPageFormat.roll80);
        return bytes.isNotEmpty;
      },
    );

    final sale = _sampleSale();
    final bytes80 = await service.buildReceiptPdf(sale, isRoll58: false);
    final bytes58 = await service.buildReceiptPdf(sale, isRoll58: true);

    expect(bytes80.length, greaterThan(100));
    expect(String.fromCharCodes(bytes80.take(4)), '%PDF');
    expect(bytes58.length, greaterThan(100));

    final savedPath = await service.saveReceiptPdf(sale);
    expect(File(savedPath).existsSync(), isTrue);
    expect(savedPath, contains('struk_INV-2026-001.pdf'));
  });

  test('web saver reports a rejected download instead of claiming success',
      () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    var sharedFileName = '';

    final savedName = await web_saver.saveReceiptPdfBytes(
      bytes,
      'struk_INV-2026-001.pdf',
      shareHandler: (receivedBytes, fileName) async {
        expect(receivedBytes, bytes);
        sharedFileName = fileName;
        return true;
      },
    );

    expect(savedName, 'struk_INV-2026-001.pdf');
    expect(sharedFileName, savedName);

    await expectLater(
      web_saver.saveReceiptPdfBytes(
        bytes,
        'struk_INV-2026-001.pdf',
        shareHandler: (_, __) async => false,
      ),
      throwsStateError,
    );
  });

  testWidgets('receipt size selection is used for both saving and printing',
      (tester) async {
    final savedBytes = <Uint8List>[];
    final printedBytes = <Uint8List>[];
    final sale = _sampleSale();
    final service = ReceiptPdfService(
      saveHandler: (bytes, _) async {
        savedBytes.add(bytes);
        return 'struk_INV-2026-001.pdf';
      },
      printHandler: (onLayout, _) async {
        printedBytes.add(await onLayout(PdfPageFormat.roll80));
        return true;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReceiptPreviewDialog(sale: sale, pdfService: service),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thermal 58 mm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan PDF'));
    await tester.pumpAndSettle();
    expect(_pdfPageWidth(savedBytes.single),
        closeTo(58 * PdfPageFormat.mm, 0.001));

    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();
    expect(
      _pdfPageWidth(printedBytes.single),
      closeTo(58 * PdfPageFormat.mm, 0.001),
    );
    expect(
      find.textContaining('Permintaan cetak diteruskan ke browser'),
      findsOneWidget,
    );

    await tester.tap(find.text('Thermal 80 mm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan PDF'));
    await tester.pumpAndSettle();
    expect(
      _pdfPageWidth(savedBytes.last),
      closeTo(80 * PdfPageFormat.mm, 0.001),
    );
  });

  testWidgets(
      'ReceiptPreviewDialog displays receipt info, saves PDF, and handles print failure',
      (tester) async {
    var printAttempts = 0;
    final service = ReceiptPdfService(
      saveHandler: (bytes, fileName) async => 'C:\\Docs\\$fileName',
      printHandler: (onLayout, name) async {
        printAttempts++;
        throw Exception('Printer offline');
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReceiptPreviewDialog(
            sale: _sampleSale(),
            pdfService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Apotek Arrahmanfarma'), findsOneWidget);
    expect(find.text('INV-2026-001'), findsOneWidget);
    expect(find.text('Kasir 1'), findsOneWidget);
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    expect(find.text('Rp 14.000'), findsWidgets);
    expect(find.text('Rp 20.000'), findsOneWidget);
    expect(find.text('Rp 6.000'), findsOneWidget);
    expect(find.text('Tunai'), findsOneWidget);

    await tester.tap(find.text('Simpan PDF'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PDF struk disimpan di:'), findsOneWidget);

    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();
    expect(printAttempts, 1);
    expect(find.textContaining('Gagal mencetak struk:'), findsOneWidget);
  });

  testWidgets('ReceiptPreviewDialog reports when print dialog cannot open',
      (tester) async {
    final service = ReceiptPdfService(
      printHandler: (_, __) async => false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReceiptPreviewDialog(
            sale: _sampleSale(),
            pdfService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();

    expect(find.text('Dialog cetak tidak dapat dibuka.'), findsOneWidget);
  });
}

Sale _sampleSale() => Sale(
      id: 'sale-1',
      invoiceNumber: 'INV-2026-001',
      totalAmount: 14000,
      paidAmount: 20000,
      changeAmount: 6000,
      paymentMethod: PaymentMethod.cash,
      status: SaleStatus.completed,
      customerName: 'Budi',
      notes: 'Resep umum',
      userId: 'user-1',
      user: const SaleUser(
        id: 'user-1',
        username: 'kasir1',
        fullName: 'Kasir 1',
      ),
      items: const [
        SaleItem(
          id: 'item-1',
          saleId: 'sale-1',
          productId: 'prod-1',
          productName: 'Paracetamol 500 mg',
          productCode: 'PARA-500',
          quantity: 2,
          sellingPrice: 7000,
          subtotal: 14000,
        ),
      ],
      createdAt: DateTime(2026, 12, 2, 14, 30),
      updatedAt: DateTime(2026, 12, 2, 14, 30),
    );

double _pdfPageWidth(Uint8List bytes) {
  final mediaBox = RegExp(
    r'/MediaBox\s*\[\s*0\s+0\s+([\d.]+)',
  ).firstMatch(String.fromCharCodes(bytes));
  if (mediaBox == null) {
    throw StateError('PDF does not contain a MediaBox width.');
  }
  return double.parse(mediaBox.group(1)!);
}
