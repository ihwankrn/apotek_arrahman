import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/products/presentation/product_page.dart';

void main() {
  testWidgets('shows loading then empty state from product API',
      (WidgetTester tester) async {
    final productResponse = Completer<http.Response>();
    final api = _api((request) {
      if (request.url.path == '/api/v1/products') {
        return productResponse.future;
      }
      return Future.value(_optionsResponse(request.url.path));
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ProductPage(apiClient: api))),
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    productResponse.complete(
      http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
        200,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada produk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'product form loads relation dropdowns and validates required fields',
      (WidgetTester tester) async {
    final api = _api(
      (request) async => request.url.path == '/api/v1/products'
          ? http.Response(
              '{"data":[],"total":0,"page":1,"limit":10}',
              200,
            )
          : _optionsResponse(request.url.path),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ProductPage(apiClient: api))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Kategori *'), findsOneWidget);
    expect(find.text('Satuan dasar *'), findsOneWidget);
    expect(find.text('Supplier (opsional)'), findsOneWidget);
    expect(find.text('Stok awal'), findsOneWidget);

    await tester.tap(find.text('Tambah Produk').last);
    await tester.pumpAndSettle();
    expect(find.text('Kategori wajib dipilih.'), findsOneWidget);
    expect(find.text('Satuan dasar wajib dipilih.'), findsOneWidget);
    expect(find.text('Nama produk wajib diisi.'), findsOneWidget);
    expect(find.text('Kode produk wajib diisi.'), findsOneWidget);
    expect(find.text('Masukkan angka nol atau lebih.'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('product form can select category, base unit and supplier',
      (WidgetTester tester) async {
    final api = _api(
      (request) async => request.url.path == '/api/v1/products'
          ? http.Response('{"data":[],"total":0,"page":1,"limit":10}', 200)
          : _optionsResponse(request.url.path),
    );
    addTearDown(api.close);
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ProductPage(apiClient: api))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Produk'));
    await tester.pumpAndSettle();

    final relationFields = find.byType(DropdownButtonFormField<int>);
    expect(relationFields, findsNWidgets(2));
    await tester.tap(relationFields.at(0));
    await tester.pumpAndSettle();
    expect(find.text('Obat Bebas'), findsOneWidget);
    await tester.tap(find.text('Obat Bebas').last);
    await tester.pumpAndSettle();

    final supplierField = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(DropdownButtonFormField<int?>),
    );
    await tester.tap(supplierField);
    await tester.pumpAndSettle();
    expect(find.text('PT Farmasi'), findsOneWidget);
    await tester.tap(find.text('PT Farmasi').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>).last);
    await tester.pumpAndSettle();
    expect(find.text('Tablet (tab)'), findsOneWidget);
    await tester.tap(find.text('Tablet (tab)').last);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('form shows relation loading errors and retry action',
      (WidgetTester tester) async {
    final api = _api((request) async {
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          '{"data":[],"total":0,"page":1,"limit":10}',
          200,
        );
      }
      return http.Response('{"message":"Lookup service unavailable"}', 503);
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ProductPage(apiClient: api))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Produk'));
    await tester.pumpAndSettle();

    expect(find.textContaining('gangguan'), findsWidgets);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(
        find.text(
            'Kategori aktif dan satuan aktif diperlukan sebelum produk dapat disimpan.'),
        findsNothing);
    expect(tester.takeException(), isNull);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

http.Response _optionsResponse(String path) {
  final Object value = switch (path) {
    '/api/v1/categories' => {
        'id': 1,
        'name': 'Obat Bebas',
        'description': 'Obat tanpa resep',
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
    '/api/v1/units' => {
        'id': 2,
        'name': 'Tablet',
        'symbol': 'tab',
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
    _ => {
        'id': 3,
        'name': 'PT Farmasi',
        'phone': null,
        'email': null,
        'address': null,
        'contactPerson': null,
        'notes': null,
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
  };
  return http.Response(
    jsonEncode({
      'data': [value],
      'total': 1,
      'page': 1,
      'limit': 100,
    }),
    200,
  );
}
