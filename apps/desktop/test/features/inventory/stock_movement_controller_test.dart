import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/inventory/application/stock_movement_controller.dart';
import 'package:apotek_desktop/features/inventory/data/stock_repository.dart';
import 'package:apotek_desktop/features/inventory/models/stock_movement.dart';

void main() {
  test('loads global movements, filters by type/search, and paginates',
      () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'data': [_movementJson()],
          'total': 15,
          'page': int.parse(request.url.queryParameters['page'] ?? '1'),
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = StockMovementController(
      repository: StockRepository(api),
    );
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items.length, 1);
    expect(controller.total, 15);
    expect(controller.totalPages, 2);

    await controller.setTypeFilter(StockMovementType.stockIn);
    expect(requests.last.url.queryParameters['type'], 'STOCK_IN');
    expect(requests.last.url.queryParameters['page'], '1');

    await controller.setSearch('DO-2026');
    expect(requests.last.url.queryParameters['search'], 'DO-2026');

    await controller.changePage(2);
    expect(requests.last.url.queryParameters['page'], '2');
  });

  test('loads product-scoped movements and exposes API errors', () async {
    var fail = false;
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      if (fail) {
        return http.Response('{"message":"Server error"}', 500);
      }
      return http.Response(
        jsonEncode({
          'data': [_movementJson()],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = StockMovementController(
      repository: StockRepository(api),
      productId: 'prod-1',
    );
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(requests.last.url.path, '/api/v1/stock/products/prod-1/movements');
    expect(controller.items.single.id, 'mov-1');

    fail = true;
    await controller.fetch();
    expect(controller.errorMessage, isNotNull);
    expect(controller.isLoading, isFalse);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _movementJson() => {
      'id': 'mov-1',
      'productId': 'prod-1',
      'type': 'STOCK_IN',
      'quantity': 10,
      'stockBefore': 5,
      'stockAfter': 15,
      'reason': 'Penerimaan',
      'reference': 'DO-2026-001',
      'userId': 'user-1',
      'createdAt': '2026-11-29T10:00:00.000Z',
      'product': {
        'id': 'prod-1',
        'name': 'Paracetamol 500 mg',
        'productCode': 'PARA-001',
        'stock': 15,
        'baseUnit': {'name': 'Tablet', 'symbol': 'tab'},
      },
      'user': null,
    };
