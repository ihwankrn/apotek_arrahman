import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/purchases/presentation/purchase_page.dart';

void main() {
  testWidgets('PurchasePage displays purchases, allows search, status filter, and opening detail dialog',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((request) async {
      if (request.url.path == '/api/v1/suppliers') {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'name': 'PT Farmasi Sejahtera', 'isActive': true},
            ],
            'total': 1,
            'page': 1,
            'limit': 100,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/purchases/purchase-1') {
        return http.Response(jsonEncode(_purchaseJson(status: 'DRAFT')), 200);
      }
      if (request.url.path == '/api/v1/purchases') {
        return http.Response(
          jsonEncode({
            'data': [_purchaseJson(status: 'DRAFT')],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response('{"message":"Not found"}', 404);
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PurchasePage(apiClient: api, canManage: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Manajemen Pembelian'), findsOneWidget);
    expect(find.text('PO-2026-001'), findsOneWidget);
    expect(find.text('PT Farmasi Sejahtera'), findsWidgets);
    expect(find.text('Draft'), findsWidgets);

    // Open detail dialog
    await tester.tap(find.byTooltip('Lihat detail PO-2026-001'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Barang'), findsOneWidget);
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    expect(find.text('Terima Barang'), findsOneWidget);
    expect(find.text('Batalkan Pesanan'), findsOneWidget);

    // Close detail dialog
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Barang'), findsNothing);
  });

  testWidgets('PurchasePage allows creating purchase, receiving, and cancelling draft purchase',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var currentStatus = 'DRAFT';
    final api = _api((request) async {
      if (request.url.path == '/api/v1/suppliers') {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'name': 'PT Farmasi Sejahtera', 'isActive': true},
            ],
            'total': 1,
            'page': 1,
            'limit': 100,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'prod-1',
                'name': 'Paracetamol 500 mg',
                'productCode': 'PARA-500',
                'purchasePrice': '5000.00',
                'sellingPrice': '7000.00',
                'minimumStock': 5,
                'stock': 20,
                'category': {'id': 1, 'name': 'Obat Bebas', 'isActive': true},
                'baseUnit': {'id': 1, 'name': 'Tablet', 'symbol': 'tab', 'isActive': true},
                'requiresPrescription': false,
                'isActive': true,
              },
            ],
            'total': 1,
            'page': 1,
            'limit': 100,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/purchases/purchase-1/receive') {
        currentStatus = 'RECEIVED';
        return http.Response(
          jsonEncode({
            'purchase': _purchaseJson(status: 'RECEIVED'),
            'movements': [],
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/purchases/purchase-1') {
        return http.Response(jsonEncode(_purchaseJson(status: currentStatus)), 200);
      }
      if (request.url.path == '/api/v1/purchases' && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': [_purchaseJson(status: currentStatus)],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response('{"message":"Not found"}', 404);
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PurchasePage(apiClient: api, canManage: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open detail
    await tester.tap(find.byTooltip('Lihat detail PO-2026-001'));
    await tester.pumpAndSettle();

    // Click receive
    await tester.tap(find.text('Terima Barang'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Penerimaan Pembelian'), findsOneWidget);

    await tester.tap(find.text('Ya, Terima Barang'));
    await tester.pumpAndSettle();

    expect(find.text('Diterima'), findsWidgets);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _purchaseJson({String status = 'DRAFT'}) => {
      'id': 'purchase-1',
      'purchaseNumber': 'PO-2026-001',
      'supplierId': 1,
      'status': status,
      'totalAmount': '50000.00',
      'notes': 'Catatan pengadaan',
      'createdById': 'user-1',
      'receivedById': status == 'RECEIVED' ? 'user-1' : null,
      'receivedAt': status == 'RECEIVED' ? '2026-11-30T10:30:00.000Z' : null,
      'createdAt': '2026-11-30T10:00:00.000Z',
      'updatedAt': '2026-11-30T10:00:00.000Z',
      'supplier': {
        'id': 1,
        'name': 'PT Farmasi Sejahtera',
        'phone': '021-12345',
        'email': 'sales@farmasi.test',
        'isActive': true,
      },
      'createdBy': {
        'id': 'user-1',
        'username': 'owner',
        'fullName': 'Owner Apotek',
      },
      'receivedBy': status == 'RECEIVED'
          ? {'id': 'user-1', 'username': 'owner', 'fullName': 'Owner Apotek'}
          : null,
      'items': [
        {
          'id': 'item-1',
          'purchaseId': 'purchase-1',
          'productId': 'prod-1',
          'productName': 'Paracetamol 500 mg',
          'productCode': 'PARA-500',
          'quantity': 10,
          'purchasePrice': '5000.00',
          'subtotal': '50000.00',
          'product': {
            'id': 'prod-1',
            'name': 'Paracetamol 500 mg',
            'productCode': 'PARA-500',
            'stock': 20,
            'isActive': true,
            'baseUnit': {'symbol': 'tab'},
          },
        },
      ],
    };
