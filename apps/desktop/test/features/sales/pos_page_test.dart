import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/sales/presentation/pos_page.dart';

void main() {
  testWidgets('PosPage restricts access when canUsePos is false',
      (tester) async {
    var apiCalled = false;
    final api = _api((_) async {
      apiCalled = true;
      return http.Response('{}', 200);
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
          home: Scaffold(body: PosPage(apiClient: api, canUsePos: false))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Akses Kasir Dibatasi'), findsOneWidget);
    expect(apiCalled, isFalse);
  });

  testWidgets('optional note remains accessible at normal and small sizes',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((_) async => http.Response(
          jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 50}),
          200,
        ));
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: PosPage(apiClient: api))),
    );
    await tester.pumpAndSettle();

    final notesField = find.widgetWithText(TextField, 'Catatan (opsional)');
    expect(notesField, findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1280, 480);
    await tester.pumpAndSettle();
    await tester.ensureVisible(notesField);
    await tester.pumpAndSettle();

    var notesRect = tester.getRect(notesField);
    expect(notesRect.top, greaterThanOrEqualTo(0));
    expect(notesRect.bottom, lessThanOrEqualTo(480));
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(640, 480);
    await tester.pumpAndSettle();
    await tester.ensureVisible(notesField);
    await tester.pumpAndSettle();

    expect(notesField, findsOneWidget);
    notesRect = tester.getRect(notesField);
    expect(notesRect.top, greaterThanOrEqualTo(0));
    expect(notesRect.bottom, lessThanOrEqualTo(480));
    expect(tester.takeException(), isNull);
  });

  testWidgets('PosPage adds product, computes change, and submits CASH sale',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, Object?>? postedSale;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/sales') {
        postedSale = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(
          jsonEncode({
            'id': 'sale-1',
            'invoiceNumber': 'INV-2026-001',
            'totalAmount': '7000.00',
            'paidAmount': '10000.00',
            'changeAmount': '3000.00',
            'paymentMethod': 'CASH',
            'status': 'COMPLETED',
            'userId': 'user-1',
            'user': {
              'id': 'user-1',
              'username': 'kasir',
              'fullName': 'Kasir 1'
            },
            'items': [
              {
                'id': 'item-1',
                'saleId': 'sale-1',
                'productId': 'prod-1',
                'productName': 'Paracetamol 500 mg',
                'productCode': 'PARA-500',
                'quantity': 1,
                'sellingPrice': '7000.00',
                'subtotal': '7000.00',
              },
            ],
            'createdAt': '2026-12-02T10:00:00.000Z',
            'updatedAt': '2026-12-02T10:00:00.000Z',
          }),
          201,
        );
      }
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 'prod-1',
              'category': {'id': 1, 'name': 'Obat Bebas', 'isActive': true},
              'supplier': null,
              'name': 'Paracetamol 500 mg',
              'productCode': 'PARA-500',
              'purchasePrice': '5000.00',
              'sellingPrice': '7000.00',
              'minimumStock': 5,
              'stock': 20,
              'baseUnit': {
                'id': 1,
                'name': 'Tablet',
                'symbol': 'tab',
                'isActive': true,
              },
              'requiresPrescription': false,
              'isActive': true,
              'barcodes': [],
              'productUnits': [],
            },
          ],
          'total': 1,
          'page': 1,
          'limit': 50,
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: PosPage(apiClient: api))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Uang Diterima (Rp)'),
      '10000',
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp 3.000'), findsOneWidget);

    await tester.tap(find.text('Bayar & Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Pembayaran'), findsOneWidget);

    await tester.tap(find.text('Proses Pembayaran'));
    await tester.pumpAndSettle();

    expect(postedSale, {
      'paymentMethod': 'CASH',
      'paidAmount': 10000,
      'items': [
        {'productId': 'prod-1', 'quantity': 1},
      ],
    });
    expect(find.text('Transaksi Berhasil'), findsOneWidget);
    expect(find.textContaining('INV-2026-001'), findsOneWidget);
  });

  testWidgets('PosPage notes field fits without overflow on compact desktop height',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 620);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((request) async {
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 'prod-1',
              'category': {'id': 1, 'name': 'Obat Bebas', 'isActive': true},
              'supplier': null,
              'name': 'Paracetamol 500 mg',
              'productCode': 'PARA-500',
              'purchasePrice': '5000.00',
              'sellingPrice': '7000.00',
              'minimumStock': 5,
              'stock': 20,
              'baseUnit': {
                'id': 1,
                'name': 'Tablet',
                'symbol': 'tab',
                'isActive': true,
              },
              'requiresPrescription': false,
              'isActive': true,
              'barcodes': [],
              'productUnits': [],
            },
          ],
          'total': 1,
          'page': 1,
          'limit': 50,
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: PosPage(apiClient: api))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    final notesField = find.widgetWithText(TextField, 'Catatan (opsional)');
    await tester.ensureVisible(notesField);
    await tester.enterText(notesField, 'Catatan uji di layar kecil');
    await tester.pumpAndSettle();

    expect(find.text('Catatan uji di layar kecil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}
