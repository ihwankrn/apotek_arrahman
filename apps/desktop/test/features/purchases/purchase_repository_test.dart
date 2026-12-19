import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/purchases/data/purchase_repository.dart';
import 'package:apotek_desktop/features/purchases/models/purchase.dart';

void main() {
  test('fetchPurchases encodes query parameters and parses page', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'data': [_purchaseJson()],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final repo = PurchaseRepository(api);
    final page = await repo.fetchPurchases(
      page: 1,
      limit: 10,
      status: PurchaseStatus.draft,
      supplierId: 1,
      search: 'PO-2026',
    );

    expect(captured.url.path, '/api/v1/purchases');
    expect(captured.url.queryParameters, {
      'page': '1',
      'limit': '10',
      'status': 'DRAFT',
      'supplierId': '1',
      'search': 'PO-2026',
    });
    expect(page.items.single.purchaseNumber, 'PO-2026-001');
    expect(page.items.single.totalAmount, 50000);
    expect(page.items.single.status, PurchaseStatus.draft);
  });

  test('createPurchase sends payload and returns created purchase', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_purchaseJson()), 201);
    });
    addTearDown(api.close);

    final repo = PurchaseRepository(api);
    final created = await repo.createPurchase(
      purchaseNumber: 'PO-2026-001',
      supplierId: 1,
      notes: 'Test notes',
      items: [
        {'productId': 'prod-1', 'quantity': 10, 'purchasePrice': 5000},
      ],
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/v1/purchases');
    expect(jsonDecode(captured.body), {
      'purchaseNumber': 'PO-2026-001',
      'supplierId': 1,
      'notes': 'Test notes',
      'items': [
        {'productId': 'prod-1', 'quantity': 10, 'purchasePrice': 5000},
      ],
    });
    expect(created.purchaseNumber, 'PO-2026-001');
  });

  test('receivePurchase and cancelPurchase call respective endpoints', () async {
    final calls = <String>[];
    final api = _api((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.url.path.endsWith('/receive')) {
        return http.Response(
          jsonEncode({
            'purchase': _purchaseJson(status: 'RECEIVED'),
            'movements': [],
          }),
          200,
        );
      }
      return http.Response(jsonEncode(_purchaseJson(status: 'CANCELLED')), 200);
    });
    addTearDown(api.close);

    final repo = PurchaseRepository(api);
    final received = await repo.receivePurchase('p-1');
    expect(received.status, PurchaseStatus.received);
    expect(calls.last, 'POST /api/v1/purchases/p-1/receive');

    final cancelled = await repo.cancelPurchase('p-1');
    expect(cancelled.status, PurchaseStatus.cancelled);
    expect(calls.last, 'POST /api/v1/purchases/p-1/cancel');
  });

  test('throws ApiException on invalid JSON shape', () async {
    final api = _api((_) async => http.Response('{"invalid":true}', 200));
    addTearDown(api.close);

    final repo = PurchaseRepository(api);
    expect(
      () => repo.fetchPurchases(page: 1, limit: 10),
      throwsA(isA<ApiException>()),
    );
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
      'notes': 'Test notes',
      'createdById': 'user-1',
      'receivedById': null,
      'receivedAt': null,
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
      'receivedBy': null,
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
