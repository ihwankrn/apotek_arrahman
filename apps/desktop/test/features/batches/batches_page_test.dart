import 'dart:convert';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/batches/presentation/batches_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('BatchesPage renders expiry summary cards and batch table',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient((request) async {
        if (request.url.path == '/api/v1/batches/alerts/summary') {
          return http.Response(
            jsonEncode({
              'daysAhead': 30,
              'totalActiveBatches': 4,
              'expiredCount': 1,
              'expiringSoonCount': 2,
              'alerts': [],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 'b-1',
                'productId': 'p-1',
                'batchNumber': 'LOT-2026-A',
                'expiryDate': '2026-12-25T00:00:00.000Z',
                'initialQuantity': 50,
                'remainingQuantity': 20,
                'purchasePrice': 2500,
                'isActive': true,
                'daysUntilExpiry': 5,
                'expiryStatus': 'EXPIRING_SOON',
                'product': {
                  'id': 'p-1',
                  'name': 'Paracetamol 500mg',
                  'productCode': 'PARA-500',
                  'baseUnit': {'id': 1, 'name': 'Strip', 'symbol': 'str'},
                },
              },
            ],
            'meta': {
              'total': 1,
              'page': 1,
              'limit': 15,
              'totalPages': 1,
              'daysAhead': 30,
            },
          }),
          200,
        );
      }),
      accessTokenProvider: () async => 'token',
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BatchesPage(apiClient: api, canManage: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Batch & Kedaluwarsa'), findsOneWidget);
    expect(find.text('LOT-2026-A'), findsOneWidget);
    expect(find.text('Paracetamol 500mg'), findsOneWidget);
    expect(find.text('20 / 50 str'), findsOneWidget);
    expect(find.text('Tambah Batch'), findsOneWidget);
  });
}
