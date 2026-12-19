import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/categories/data/category_repository.dart';
import 'package:apotek_desktop/features/inventory/data/inventory_repository.dart';
import 'package:apotek_desktop/features/products/data/product_repository.dart';

void main() {
  test('inventory fetch reuses Product API search and category parameters',
      () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'data': [_productJson()],
          'total': 1,
          'page': 2,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final result = await _repository(api).fetch(
      page: 2,
      limit: 10,
      search: 'PARA',
      categoryId: 4,
    );

    expect(captured.method, 'GET');
    expect(captured.url.path, '/api/v1/products');
    expect(captured.url.queryParameters, {
      'page': '2',
      'limit': '10',
      'search': 'PARA',
      'categoryId': '4',
    });
    expect(result.items.single.product.stock, 2);
    expect(result.total, 1);
  });

  test('loads filter categories through paginated Category API', () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      if (request.url.path == '/api/v1/categories') {
        final page = request.url.queryParameters['page'];
        return http.Response(
          jsonEncode({
            'data': [
              _categoryJson(id: page == '1' ? 1 : 2),
            ],
            'total': 2,
            'page': int.parse(page!),
            'limit': 100,
          }),
          200,
        );
      }
      return http.Response('{"data":[],"total":0,"page":1,"limit":10}', 200);
    });
    addTearDown(api.close);

    final categories = await _repository(api).fetchCategories();

    expect(categories.map((item) => item.id), [1, 2]);
    expect(
      requests.map((request) => request.url.queryParameters['page']),
      containsAll(['1', '2']),
    );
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

Map<String, Object?> _categoryJson({int id = 1}) => {
      'id': id,
      'name': 'Obat Bebas $id',
      'description': null,
      'isActive': true,
      'createdAt': null,
      'updatedAt': null,
    };

Map<String, Object?> _productJson() => {
      'id': 'product-1',
      'category': _categoryJson(),
      'supplier': null,
      'name': 'Paracetamol',
      'productCode': 'PARA-500',
      'brand': null,
      'description': null,
      'purchasePrice': '1000.00',
      'sellingPrice': '1500.00',
      'minimumStock': 5,
      'stock': 2,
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
