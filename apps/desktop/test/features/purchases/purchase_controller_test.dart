import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/purchases/application/purchase_controller.dart';
import 'package:apotek_desktop/features/purchases/data/purchase_repository.dart';
import 'package:apotek_desktop/features/purchases/models/purchase.dart';

void main() {
  test('PurchaseController fetches purchases with filters and pagination', () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'data': [_purchaseJson()],
          'total': 15,
          'page': int.parse(request.url.queryParameters['page'] ?? '1'),
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = PurchaseController(repository: PurchaseRepository(api));
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items.length, 1);
    expect(controller.total, 15);
    expect(controller.totalPages, 2);

    await controller.setStatusFilter(PurchaseStatus.received);
    expect(requests.last.url.queryParameters['status'], 'RECEIVED');
    expect(requests.last.url.queryParameters['page'], '1');

    await controller.setSupplierIdFilter(2);
    expect(requests.last.url.queryParameters['supplierId'], '2');

    await controller.setSearch('PO-2026');
    expect(requests.last.url.queryParameters['search'], 'PO-2026');

    await controller.changePage(2);
    expect(requests.last.url.queryParameters['page'], '2');
  });

  test('PurchaseController handles create, receive, cancel and exposes errors', () async {
    var fail = false;
    final api = _api((request) async {
      if (fail) {
        return http.Response('{"message":"Validation failed"}', 400);
      }
      if (request.url.path == '/api/v1/purchases' && request.method == 'POST') {
        return http.Response(jsonEncode(_purchaseJson()), 201);
      }
      if (request.url.path.endsWith('/receive')) {
        return http.Response(
          jsonEncode({
            'purchase': _purchaseJson(status: 'RECEIVED'),
            'movements': [],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/cancel')) {
        return http.Response(jsonEncode(_purchaseJson(status: 'CANCELLED')), 200);
      }
      return http.Response(
        jsonEncode({'data': [_purchaseJson()], 'total': 1, 'page': 1, 'limit': 10}),
        200,
      );
    });
    addTearDown(api.close);

    final controller = PurchaseController(repository: PurchaseRepository(api));
    addTearDown(controller.dispose);

    final created = await controller.createPurchase(
      supplierId: 1,
      items: [
        {'productId': 'prod-1', 'quantity': 5, 'purchasePrice': 5000},
      ],
    );
    expect(created, isNotNull);
    expect(created?.purchaseNumber, 'PO-2026-001');

    final received = await controller.receivePurchase('purchase-1');
    expect(received?.status, PurchaseStatus.received);

    final cancelled = await controller.cancelPurchase('purchase-1');
    expect(cancelled?.status, PurchaseStatus.cancelled);

    fail = true;
    final failed = await controller.receivePurchase('purchase-1');
    expect(failed, isNull);
    expect(controller.submitError, 'Validation failed');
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
      'totalAmount': '25000.00',
      'notes': null,
      'createdById': 'user-1',
      'receivedById': null,
      'receivedAt': null,
      'createdAt': '2026-11-30T10:00:00.000Z',
      'updatedAt': '2026-11-30T10:00:00.000Z',
      'supplier': {'id': 1, 'name': 'PT Farmasi', 'isActive': true},
      'createdBy': {'id': 'user-1', 'username': 'owner', 'fullName': 'Owner'},
      'receivedBy': null,
      'items': [],
    };
