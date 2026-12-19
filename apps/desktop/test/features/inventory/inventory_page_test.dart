import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/inventory/presentation/inventory_page.dart';

void main() {
  testWidgets('shows loading then backend empty state', (tester) async {
    final productResponse = Completer<http.Response>();
    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        return productResponse.future;
      }
      return http.Response(
        '{"data":[],"total":0,"page":1,"limit":100}',
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(_page(api));
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    productResponse.complete(
      http.Response('{"data":[],"total":0,"page":1,"limit":10}', 200),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada data stok'), findsOneWidget);
    expect(find.text('Data stok akan muncul dari daftar produk backend.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows API error and retries successfully', (tester) async {
    var fail = true;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        if (fail) {
          return http.Response('{"message":"Service unavailable"}', 503);
        }
        return http.Response(
          jsonEncode({
            'data': [_productJson()],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response(
        '{"data":[],"total":0,"page":1,"limit":100}',
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(_page(api));
    await tester.pumpAndSettle();
    expect(find.text('Coba Lagi'), findsOneWidget);

    fail = false;
    await tester.ensureVisible(find.text('Coba Lagi'));
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Produk untuk Inventory'), findsOneWidget);
    expect(find.text('Inventory & Stok Barang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('submits Stock IN with confirmation and refreshes inventory',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var currentStock = 2;
    Map<String, Object?>? postedBody;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          jsonEncode({
            'data': [_productJson(stock: currentStock)],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/stock/in') {
        postedBody = jsonDecode(request.body) as Map<String, Object?>;
        currentStock = 12;
        return http.Response(
          jsonEncode(_movementJson(
            type: 'STOCK_IN',
            quantity: 10,
            stockBefore: 2,
            stockAfter: 12,
          )),
          201,
        );
      }
      return http.Response('{"data":[],"total":0,"page":1,"limit":100}', 200);
    });
    addTearDown(api.close);

    await tester.pumpWidget(_page(api));
    await tester.pumpAndSettle();
    expect(find.text('2 tab'), findsOneWidget);

    await tester.tap(find.text('Stok Masuk'));
    await tester.pumpAndSettle();

    // Select product from dropdown
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('INV-001').last);
    await tester.pumpAndSettle();

    // Enter quantity, reason, reference
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Masuk'),
      '10',
    );
    await tester.pumpAndSettle();
    expect(find.text('12 tab'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Alasan / Catatan (opsional)'),
      'Restock supplier',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'No. Referensi / Dokumen (opsional)'),
      'DO-2026-01',
    );

    await tester.tap(find.text('Simpan Stok Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Stok Masuk'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(postedBody, {
      'productId': 'inventory-product',
      'quantity': 10,
      'reason': 'Restock supplier',
      'reference': 'DO-2026-01',
    });
    expect(find.text('12 tab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('validates Stock OUT exceeding stock and submits valid Stock OUT',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var currentStock = 5;
    var stockOutCalled = false;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          jsonEncode({
            'data': [_productJson(stock: currentStock)],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/stock/out') {
        stockOutCalled = true;
        currentStock = 2;
        return http.Response(
          jsonEncode(_movementJson(
            type: 'STOCK_OUT',
            quantity: 3,
            stockBefore: 5,
            stockAfter: 2,
          )),
          201,
        );
      }
      return http.Response('{"data":[],"total":0,"page":1,"limit":100}', 200);
    });
    addTearDown(api.close);

    await tester.pumpWidget(_page(api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stok Keluar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('INV-001').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Keluar'),
      '10',
    );
    await tester.tap(find.text('Simpan Stok Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Jumlah melebihi stok tersedia (5).'), findsOneWidget);
    expect(stockOutCalled, isFalse);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jumlah Keluar'),
      '3',
    );
    await tester.tap(find.text('Simpan Stok Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(stockOutCalled, isTrue);
    expect(find.text('2 tab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('submits Stock Adjustment and shows difference preview',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var currentStock = 10;
    Map<String, Object?>? postedBody;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          jsonEncode({
            'data': [_productJson(stock: currentStock)],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/stock/adjustment') {
        postedBody = jsonDecode(request.body) as Map<String, Object?>;
        currentStock = 7;
        return http.Response(
          jsonEncode({
            'difference': -3,
            'movement': _movementJson(
              type: 'STOCK_ADJUSTMENT',
              quantity: 3,
              stockBefore: 10,
              stockAfter: 7,
            ),
          }),
          201,
        );
      }
      return http.Response('{"data":[],"total":0,"page":1,"limit":100}', 200);
    });
    addTearDown(api.close);

    await tester.pumpWidget(_page(api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stok Opname'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('INV-001').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Stok Fisik Aktual'),
      '7',
    );
    await tester.pumpAndSettle();
    expect(find.text('-3 tab'), findsOneWidget);

    await tester.tap(find.text('Simpan Stok Opname'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Stok Opname'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(postedBody, {
      'productId': 'inventory-product',
      'actualStock': 7,
    });
    expect(find.text('7 tab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loads global movement history and product movement detail',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          jsonEncode({
            'data': [_productJson(stock: 12)],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      if (request.url.path == '/api/v1/stock/movements') {
        return http.Response(
          jsonEncode({
            'data': [
              _movementJson(
                type: 'STOCK_IN',
                quantity: 10,
                stockBefore: 2,
                stockAfter: 12,
              ),
            ],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      if (request.url.path ==
          '/api/v1/stock/products/inventory-product/movements') {
        return http.Response(
          jsonEncode({
            'data': [
              _movementJson(
                type: 'STOCK_OUT',
                quantity: 1,
                stockBefore: 13,
                stockAfter: 12,
              ),
            ],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response('{"data":[],"total":0,"page":1,"limit":100}', 200);
    });
    addTearDown(api.close);

    await tester.pumpWidget(_page(api));
    await tester.pumpAndSettle();

    // Open product movement detail
    await tester.tap(find.byTooltip('Riwayat mutasi Produk untuk Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Mutasi Produk'), findsOneWidget);
    expect(find.text('Stok Keluar'), findsWidgets);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    // Switch to global Riwayat Mutasi tab
    await tester.tap(find.text('Riwayat Mutasi'));
    await tester.pumpAndSettle();
    expect(find.text('Owner Apotek'), findsOneWidget);
    expect(find.text('2 → 12 tab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _page(ApiClient api) => MaterialApp(
      home: Scaffold(body: InventoryPage(apiClient: api)),
    );

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _productJson({int stock = 2}) => {
      'id': 'inventory-product',
      'category': {
        'id': 1,
        'name': 'Obat Bebas',
        'description': null,
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
      'supplier': null,
      'name': 'Produk untuk Inventory',
      'productCode': 'INV-001',
      'brand': null,
      'description': null,
      'purchasePrice': '1000',
      'sellingPrice': '1500',
      'minimumStock': 5,
      'stock': stock,
      'baseUnit': {
        'id': 1,
        'name': 'Tablet',
        'symbol': 'tab',
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
      'medicineType': null,
      'requiresPrescription': false,
      'isActive': true,
      'barcodes': [],
      'productUnits': [],
      'createdAt': null,
      'updatedAt': null,
    };

Map<String, Object?> _movementJson({
  required String type,
  required int quantity,
  required int stockBefore,
  required int stockAfter,
}) =>
    {
      'id': 'mov-1',
      'productId': 'inventory-product',
      'type': type,
      'quantity': quantity,
      'stockBefore': stockBefore,
      'stockAfter': stockAfter,
      'reason': 'Penerimaan barang',
      'reference': 'DO-2026-001',
      'userId': 'user-1',
      'createdAt': '2026-11-29T10:00:00.000Z',
      'product': {
        'id': 'inventory-product',
        'name': 'Produk untuk Inventory',
        'productCode': 'INV-001',
        'stock': stockAfter,
        'baseUnit': {'name': 'Tablet', 'symbol': 'tab'},
      },
      'user': {
        'id': 'user-1',
        'username': 'owner',
        'fullName': 'Owner Apotek',
      },
    };
