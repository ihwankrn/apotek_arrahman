import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/suppliers/presentation/supplier_page.dart';

void main() {
  testWidgets('shows loading and empty state from backend response',
      (WidgetTester tester) async {
    final response = Completer<http.Response>();
    final api = _api((_) => response.future);
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SupplierPage(apiClient: api))),
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    response.complete(
      http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
        200,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada supplier'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('supplier form validates required name and email',
      (WidgetTester tester) async {
    final api = _api(
      (_) async => http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
        200,
      ),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SupplierPage(apiClient: api))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Supplier'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email (opsional)'),
      'not-an-email',
    );
    await tester.tap(find.text('Tambah').last);
    await tester.pumpAndSettle();

    expect(find.text('Nama supplier wajib diisi.'), findsOneWidget);
    expect(find.text('Format email tidak valid.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('supplier deactivation waits for confirmation',
      (WidgetTester tester) async {
    final methods = <String>[];
    final api = _api((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (request.method == 'DELETE') {
        return http.Response(
          jsonEncode(_supplierJson(isActive: false)),
          200,
        );
      }
      if (request.method == 'GET' && methods.length == 1) {
        return http.Response(
          jsonEncode({
            'data': [_supplierJson()],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
        200,
      );
    });
    addTearDown(api.close);
    tester.view.physicalSize = const Size(500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SupplierPage(apiClient: api))),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Nonaktifkan'), findsOneWidget);

    await tester.tap(find.byTooltip('Nonaktifkan'));
    await tester.pumpAndSettle();
    expect(find.text('Nonaktifkan supplier?'), findsOneWidget);
    expect(methods, ['GET /api/v1/suppliers']);

    await tester.tap(find.text('Nonaktifkan').last);
    await tester.pumpAndSettle();
    expect(methods, contains('DELETE /api/v1/suppliers/7'));
    expect(tester.takeException(), isNull);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _supplierJson({bool isActive = true}) => {
      'id': 7,
      'name': 'PT Farmasi Sejahtera',
      'phone': '021-12345',
      'email': 'sales@farmasi.test',
      'address': 'Jakarta',
      'contactPerson': 'Rina',
      'notes': null,
      'isActive': isActive,
      'createdAt': null,
      'updatedAt': null,
    };
