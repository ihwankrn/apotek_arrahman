import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/dashboard/dashboard_screen.dart';

void main() {
  testWidgets('DashboardScreen loads live OWNER metrics, low stock, and top products',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((request) async {
      if (request.url.path == '/api/v1/sales/reports/summary') {
        return http.Response(jsonEncode(_reportJson()), 200);
      }
      if (request.url.path == '/api/v1/sales') {
        return http.Response(
          jsonEncode({
            'data': [_saleJson()],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'data': [_productJson(stock: 3, minimumStock: 10)],
          'total': 1,
          'page': 1,
          'limit': 100,
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardScreen(
            apiClient: api,
            canViewReports: true,
            userFullName: 'Owner Apotek',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DATA LIVE'), findsOneWidget);
    expect(find.textContaining('Owner Apotek'), findsOneWidget);
    expect(find.text('INV-2026-099'), findsOneWidget);
    expect(find.text('Amoxicillin 500 mg'), findsWidgets);
    expect(find.text('Produk Terlaris'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DashboardScreen works for non-OWNER without calling reports/summary',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var reportCalled = false;
    final api = _api((request) async {
      if (request.url.path == '/api/v1/sales/reports/summary') {
        reportCalled = true;
        return http.Response('{"message":"Forbidden"}', 403);
      }
      if (request.url.path == '/api/v1/sales') {
        return http.Response(
          jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
          200,
        );
      }
      return http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 100}),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardScreen(
            apiClient: api,
            canViewReports: false,
            userFullName: 'Kasir 1',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(reportCalled, isFalse);
    expect(find.text('Belum ada transaksi hari ini.'), findsOneWidget);
    expect(find.text('Semua stok produk dalam kondisi aman.'), findsOneWidget);
    expect(find.text('Produk Terlaris'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DashboardScreen displays error state and retries successfully',
      (tester) async {
    var fail = true;
    final api = _api((request) async {
      if (fail) {
        return http.Response('{"message":"Server error"}', 500);
      }
      if (request.url.path == '/api/v1/sales/reports/summary') {
        return http.Response(jsonEncode(_reportJson()), 200);
      }
      if (request.url.path == '/api/v1/sales') {
        return http.Response(
          jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
          200,
        );
      }
      return http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 100}),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardScreen(apiClient: api)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Coba Lagi'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Omzet Hari Ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _reportJson() => {
      'totalRevenue': 50000,
      'transactionCount': 1,
      'averageTransaction': 50000,
      'paymentMethodBreakdown': [
        {'paymentMethod': 'CASH', 'count': 1, 'totalAmount': 50000},
      ],
      'topProducts': [
        {
          'productId': 'prod-1',
          'productName': 'Amoxicillin 500 mg',
          'productCode': 'AMOX-500',
          'totalQuantity': 5,
          'totalRevenue': 50000,
        },
      ],
      'trend': [
        {'period': '2026-12-19', 'count': 1, 'totalAmount': 50000},
      ],
    };

Map<String, Object?> _saleJson() => {
      'id': 'sale-99',
      'invoiceNumber': 'INV-2026-099',
      'totalAmount': '50000.00',
      'paidAmount': '50000.00',
      'changeAmount': '0.00',
      'paymentMethod': 'CASH',
      'status': 'COMPLETED',
      'userId': 'user-1',
      'user': {'id': 'user-1', 'username': 'owner', 'fullName': 'Owner Apotek'},
      'items': [
        {
          'id': 'item-1',
          'saleId': 'sale-99',
          'productId': 'prod-1',
          'productName': 'Amoxicillin 500 mg',
          'productCode': 'AMOX-500',
          'quantity': 5,
          'sellingPrice': '10000.00',
          'subtotal': '50000.00',
        },
      ],
      'createdAt': '2026-12-19T10:00:00.000Z',
      'updatedAt': '2026-12-19T10:00:00.000Z',
    };

Map<String, Object?> _productJson({
  required int stock,
  required int minimumStock,
}) =>
    {
      'id': 'prod-1',
      'category': {'id': 1, 'name': 'Antibiotik', 'isActive': true},
      'supplier': null,
      'name': 'Amoxicillin 500 mg',
      'productCode': 'AMOX-500',
      'purchasePrice': '8000.00',
      'sellingPrice': '10000.00',
      'minimumStock': minimumStock,
      'stock': stock,
      'baseUnit': {
        'id': 1,
        'name': 'Kapsul',
        'symbol': 'kap',
        'isActive': true,
      },
      'requiresPrescription': true,
      'isActive': true,
      'barcodes': [],
      'productUnits': [],
    };
