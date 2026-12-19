import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/categories/data/category_repository.dart';
import 'package:apotek_desktop/features/inventory/application/inventory_controller.dart';
import 'package:apotek_desktop/features/inventory/data/inventory_repository.dart';
import 'package:apotek_desktop/features/inventory/data/stock_repository.dart';
import 'package:apotek_desktop/features/products/data/product_repository.dart';
import 'package:apotek_desktop/features/inventory/models/inventory_item.dart';

void main() {
  test('loads products, filters stock status locally and category on server',
      () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'data': [
            _productJson(id: 'safe', stock: 8, minimumStock: 5),
            _productJson(id: 'low', stock: 2, minimumStock: 5),
            _productJson(id: 'empty', stock: 0, minimumStock: 0),
          ],
          'total': 3,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);
    final controller = InventoryController(repository: _repository(api));
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.total, 3);
    expect(controller.lowStockCount, 1);
    expect(controller.outOfStockCount, 1);
    controller.setStockFilter(StockFilter.low);
    expect(controller.filteredItems.single.product.id, 'low');
    controller.setStockFilter(StockFilter.out);
    expect(controller.filteredItems.single.stockStatus, StockStatus.out);

    await controller.setCategory(7);
    expect(requests.last.url.queryParameters['categoryId'], '7');
    await controller.setSearch('PARA');
    expect(requests.last.url.queryParameters['search'], 'PARA');
    expect(requests.last.url.queryParameters['page'], '1');
  });

  test('loads category filter options and reports API failures', () async {
    var fail = false;
    final api = _api((request) async {
      if (fail) {
        return http.Response('{"message":"Unavailable"}', 503);
      }
      if (request.url.path == '/api/v1/categories') {
        return http.Response(
          jsonEncode({
            'data': [_categoryJson()],
            'total': 1,
            'page': 1,
            'limit': 100,
          }),
          200,
        );
      }
      return http.Response(
        '{"data":[],"total":0,"page":1,"limit":10}',
        200,
      );
    });
    addTearDown(api.close);
    final controller = InventoryController(repository: _repository(api));
    addTearDown(controller.dispose);

    await controller.loadCategories();
    expect(controller.categories.single.name, 'Obat Bebas');
    fail = true;
    await controller.loadCategories(retry: true);
    expect(controller.categoriesError, isNotNull);
    expect(controller.isLoadingCategories, isFalse);
  });

  test('exposes loading and error state when Product API is unavailable',
      () async {
    final api =
        _api((_) async => http.Response('{"message":"Unavailable"}', 503));
    addTearDown(api.close);
    final controller = InventoryController(repository: _repository(api));
    addTearDown(controller.dispose);

    final fetch = controller.fetch();
    expect(controller.isLoading, isTrue);
    await fetch;
    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, isNotNull);
    expect(controller.items, isEmpty);
  });

  test('stock mutations refresh inventory on success and expose API errors',
      () async {
    var currentStock = 10;
    var failNext = false;
    final api = _api((request) async {
      if (failNext) {
        return http.Response(
          '{"message":"Insufficient stock for this operation"}',
          400,
        );
      }
      if (request.url.path == '/api/v1/stock/in') {
        currentStock = 15;
        return http.Response(
          jsonEncode(_movementJson('STOCK_IN', 5, 10, 15)),
          201,
        );
      }
      if (request.url.path == '/api/v1/stock/adjustment') {
        currentStock = 12;
        return http.Response(
          jsonEncode({
            'difference': -3,
            'movement': _movementJson('STOCK_ADJUSTMENT', 3, 15, 12),
          }),
          201,
        );
      }
      return http.Response(
        jsonEncode({
          'data': [
            _productJson(id: 'prod-1', stock: currentStock, minimumStock: 5),
          ],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final controller = InventoryController(
      repository: _repository(api),
      stockRepository: StockRepository(api),
    );
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items.single.product.stock, 10);

    final inResult = await controller.submitStockIn(
      productId: 'prod-1',
      quantity: 5,
      reason: 'Restock',
    );
    expect(inResult, isNotNull);
    expect(controller.items.single.product.stock, 15);

    final adjResult = await controller.submitAdjustment(
      productId: 'prod-1',
      actualStock: 12,
      reason: 'Opname',
    );
    expect(adjResult?.difference, -3);
    expect(controller.items.single.product.stock, 12);

    failNext = true;
    final outResult = await controller.submitStockOut(
      productId: 'prod-1',
      quantity: 99,
    );
    expect(outResult, isNull);
    expect(controller.submitError, 'Insufficient stock for this operation');
  });
}

InventoryRepository _repository(ApiClient api) => InventoryRepository(
      productRepository: ProductRepository(api),
      categoryRepository: CategoryRepository(api),
    );

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _categoryJson() => {
      'id': 7,
      'name': 'Obat Bebas',
      'description': null,
      'isActive': true,
      'createdAt': null,
      'updatedAt': null,
    };

Map<String, Object?> _movementJson(
  String type,
  int quantity,
  int stockBefore,
  int stockAfter,
) =>
    {
      'id': 'mov-1',
      'productId': 'prod-1',
      'type': type,
      'quantity': quantity,
      'stockBefore': stockBefore,
      'stockAfter': stockAfter,
      'reason': 'Test',
      'reference': null,
      'userId': 'user-1',
      'createdAt': '2026-11-29T10:00:00.000Z',
      'product': {
        'id': 'prod-1',
        'name': 'Paracetamol',
        'productCode': 'PARA-500',
        'stock': stockAfter,
        'baseUnit': {'name': 'Tablet', 'symbol': 'tab'},
      },
      'user': null,
    };

Map<String, Object?> _productJson({
  required String id,
  required int stock,
  required int minimumStock,
}) =>
    {
      'id': id,
      'category': _categoryJson(),
      'supplier': null,
      'name': 'Paracetamol',
      'productCode': 'PARA-500',
      'brand': null,
      'description': null,
      'purchasePrice': '1000.00',
      'sellingPrice': '1500.00',
      'minimumStock': minimumStock,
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
