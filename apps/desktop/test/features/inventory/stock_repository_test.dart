import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/inventory/data/stock_repository.dart';
import 'package:apotek_desktop/features/inventory/models/stock_movement.dart';

void main() {
  test('stockIn posts payload and parses StockMovement response', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(
        jsonEncode(_movementJson(
          type: 'STOCK_IN',
          quantity: 10,
          stockBefore: 5,
          stockAfter: 15,
        )),
        201,
      );
    });
    addTearDown(api.close);

    final repo = StockRepository(api);
    final movement = await repo.stockIn(
      productId: 'prod-1',
      quantity: 10,
      reason: 'Penerimaan barang',
      reference: 'DO-2026-001',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/v1/stock/in');
    expect(jsonDecode(captured.body), {
      'productId': 'prod-1',
      'quantity': 10,
      'reason': 'Penerimaan barang',
      'reference': 'DO-2026-001',
    });
    expect(movement.type, StockMovementType.stockIn);
    expect(movement.stockBefore, 5);
    expect(movement.stockAfter, 15);
    expect(movement.user?.fullName, 'Owner Apotek');
  });

  test('stockOut maps HTTP 400 insufficient stock error', () async {
    final api = _api((_) async {
      return http.Response(
        '{"statusCode":400,"message":"Insufficient stock for this operation"}',
        400,
      );
    });
    addTearDown(api.close);

    final repo = StockRepository(api);
    expect(
      () => repo.stockOut(productId: 'prod-1', quantity: 50),
      throwsA(
        isA<ApiException>()
            .having((e) => e.kind, 'kind', ApiExceptionKind.badRequest)
            .having((e) => e.message, 'message',
                'Insufficient stock for this operation'),
      ),
    );
  });

  test('adjust posts actualStock and parses difference + movement', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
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
    });
    addTearDown(api.close);

    final repo = StockRepository(api);
    final result = await repo.adjust(
      productId: 'prod-1',
      actualStock: 7,
      reason: 'Stock opname harian',
      reference: 'OPN-2026-001',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/v1/stock/adjustment');
    expect(jsonDecode(captured.body), {
      'productId': 'prod-1',
      'actualStock': 7,
      'reason': 'Stock opname harian',
      'reference': 'OPN-2026-001',
    });
    expect(result.difference, -3);
    expect(result.movement.type, StockMovementType.stockAdjustment);
    expect(result.movement.stockAfter, 7);
  });

  test('fetchMovements sends query params and parses paginated response',
      () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'data': [_movementJson()],
          'total': 1,
          'page': 2,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final repo = StockRepository(api);
    final page = await repo.fetchMovements(
      page: 2,
      limit: 10,
      type: StockMovementType.stockIn,
      search: 'DO-2026',
    );

    expect(captured.url.path, '/api/v1/stock/movements');
    expect(captured.url.queryParameters, {
      'page': '2',
      'limit': '10',
      'type': 'STOCK_IN',
      'search': 'DO-2026',
    });
    expect(page.total, 1);
    expect(page.page, 2);
    expect(page.items.single.product.name, 'Paracetamol 500 mg');
  });

  test('fetchProductMovements targets product movements endpoint', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'data': [_movementJson(type: 'STOCK_OUT', quantity: 2)],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final repo = StockRepository(api);
    final page = await repo.fetchProductMovements(
      productId: 'prod-1',
      page: 1,
      limit: 10,
      type: StockMovementType.stockOut,
    );

    expect(captured.url.path, '/api/v1/stock/products/prod-1/movements');
    expect(captured.url.queryParameters, {
      'page': '1',
      'limit': '10',
      'type': 'STOCK_OUT',
    });
    expect(page.items.single.type, StockMovementType.stockOut);
  });

  test('invalid movement response throws ApiException invalidResponse',
      () async {
    final api = _api((_) async => http.Response('{"unexpected":true}', 200));
    addTearDown(api.close);

    final repo = StockRepository(api);
    expect(
      () => repo.fetchMovements(page: 1, limit: 10),
      throwsA(
        isA<ApiException>()
            .having((e) => e.kind, 'kind', ApiExceptionKind.invalidResponse),
      ),
    );
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _movementJson({
  String type = 'STOCK_IN',
  int quantity = 10,
  int stockBefore = 5,
  int stockAfter = 15,
}) =>
    {
      'id': 'mov-1',
      'productId': 'prod-1',
      'type': type,
      'quantity': quantity,
      'stockBefore': stockBefore,
      'stockAfter': stockAfter,
      'reason': 'Penerimaan barang',
      'reference': 'DO-2026-001',
      'userId': 'user-1',
      'createdAt': '2026-11-29T10:00:00.000Z',
      'product': {
        'id': 'prod-1',
        'name': 'Paracetamol 500 mg',
        'productCode': 'PARA-001',
        'stock': stockAfter,
        'baseUnit': {'name': 'Tablet', 'symbol': 'tab'},
      },
      'user': {
        'id': 'user-1',
        'username': 'owner',
        'fullName': 'Owner Apotek',
      },
    };
