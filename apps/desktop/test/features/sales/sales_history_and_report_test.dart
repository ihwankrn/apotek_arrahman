import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/sales/application/sales_history_controller.dart';
import 'package:apotek_desktop/features/sales/application/sales_report_controller.dart';
import 'package:apotek_desktop/features/sales/data/sale_repository.dart';
import 'package:apotek_desktop/features/sales/models/sale.dart';
import 'package:apotek_desktop/features/sales/presentation/sales_history_page.dart';
import 'package:apotek_desktop/features/sales/presentation/sales_report_page.dart';

void main() {
  test('SalesHistoryController filters by search, paymentMethod, date, and page',
      () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'data': [_saleJson()],
          'total': 15,
          'page': int.parse(request.url.queryParameters['page'] ?? '1'),
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = SalesHistoryController(repository: SaleRepository(api));
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items.length, 1);
    expect(controller.totalPages, 2);

    await controller.setPaymentMethod(PaymentMethod.qris);
    expect(requests.last.url.queryParameters['paymentMethod'], 'QRIS');

    await controller.setSearch('INV-2026');
    expect(requests.last.url.queryParameters['search'], 'INV-2026');

    await controller.changePage(2);
    expect(requests.last.url.queryParameters['page'], '2');
  });

  test('SalesReportController loads summary and handles API errors', () async {
    var fail = false;
    final api = _api((request) async {
      if (fail) {
        return http.Response('{"message":"Forbidden"}', 403);
      }
      return http.Response(jsonEncode(_reportJson()), 200);
    });
    addTearDown(api.close);

    final controller = SalesReportController(repository: SaleRepository(api));
    addTearDown(controller.dispose);

    await controller.selectPreset(ReportPeriodPreset.today);
    expect(controller.summary?.totalRevenue, 35000);
    expect(controller.summary?.transactionCount, 2);

    fail = true;
    await controller.fetch();
    expect(controller.errorMessage, isNotNull);
  });

  testWidgets('SalesHistoryPage displays list, detail, and opens receipt preview',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var postSaleCalled = false;
    final api = _api((request) async {
      if (request.method == 'POST' && request.url.path == '/api/v1/sales') {
        postSaleCalled = true;
      }
      if (request.url.path == '/api/v1/sales/sale-1') {
        return http.Response(jsonEncode(_saleJson()), 200);
      }
      return http.Response(
        jsonEncode({'data': [_saleJson()], 'total': 1, 'page': 1, 'limit': 10}),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: SalesHistoryPage(apiClient: api))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Riwayat Transaksi Penjualan'), findsOneWidget);
    expect(find.text('INV-2026-001'), findsOneWidget);

    await tester.tap(find.byTooltip('Detail INV-2026-001'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Produk'), findsOneWidget);

    await tester.tap(find.text('Cetak Struk'));
    await tester.pumpAndSettle();
    expect(find.text('Preview Struk'), findsOneWidget);
    expect(postSaleCalled, isFalse);
  });

  testWidgets('SalesReportPage restricts non-OWNER and displays report for OWNER',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((_) async => http.Response(jsonEncode(_reportJson()), 200));
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SalesReportPage(apiClient: api, canViewReports: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Akses Laporan Dibatasi'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SalesReportPage(
            key: const ValueKey('owner-report'),
            apiClient: api,
            canViewReports: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan Penjualan'), findsOneWidget);
    expect(find.text('Rp 35.000'), findsWidgets);
    expect(find.text('Paracetamol 500 mg (PARA-500)'), findsOneWidget);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _saleJson() => {
      'id': 'sale-1',
      'invoiceNumber': 'INV-2026-001',
      'totalAmount': '14000.00',
      'paidAmount': '20000.00',
      'changeAmount': '6000.00',
      'paymentMethod': 'CASH',
      'status': 'COMPLETED',
      'userId': 'user-1',
      'user': {'id': 'user-1', 'username': 'kasir1', 'fullName': 'Kasir 1'},
      'items': [
        {
          'id': 'item-1',
          'saleId': 'sale-1',
          'productId': 'prod-1',
          'productName': 'Paracetamol 500 mg',
          'productCode': 'PARA-500',
          'quantity': 2,
          'sellingPrice': '7000.00',
          'subtotal': '14000.00',
        },
      ],
      'createdAt': '2026-12-02T10:00:00.000Z',
      'updatedAt': '2026-12-02T10:00:00.000Z',
    };

Map<String, Object?> _reportJson() => {
      'totalRevenue': 35000,
      'transactionCount': 2,
      'averageTransaction': 17500,
      'paymentMethodBreakdown': [
        {'paymentMethod': 'CASH', 'count': 1, 'totalAmount': 20000},
        {'paymentMethod': 'QRIS', 'count': 1, 'totalAmount': 15000},
      ],
      'topProducts': [
        {
          'productId': 'prod-1',
          'productName': 'Paracetamol 500 mg',
          'productCode': 'PARA-500',
          'totalQuantity': 5,
          'totalRevenue': 35000,
        },
      ],
      'trend': [
        {'period': '2026-12-02', 'count': 2, 'totalAmount': 35000},
      ],
    };
