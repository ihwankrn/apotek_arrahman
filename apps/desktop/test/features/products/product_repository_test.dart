import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/products/data/product_repository.dart';
import 'package:apotek_desktop/features/products/models/product.dart';

void main() {
  test('parses nested relations, barcodes, units and Decimal values', () {
    final product = Product.fromJson(_productJson());

    expect(product.id, 'product-1');
    expect(product.category.name, 'Obat Bebas');
    expect(product.baseUnit.symbol, 'tab');
    expect(product.supplier?.name, 'PT Farmasi');
    expect(product.purchasePrice, 5250.5);
    expect(product.barcodes.single.barcode, '8990000000001');
    expect(product.productUnits.single.unit.name, 'Strip');
    expect(product.productUnits.single.conversionFactor, 10);
  });

  test('rejects invalid Product and page response shapes', () {
    expect(
      () => Product.fromJson({'id': 12, 'name': 'Invalid'}),
      throwsFormatException,
    );
    expect(
      () => ProductPage.fromJson({'data': [], 'total': '1'}),
      throwsFormatException,
    );
  });

  test('fetch sends supported search, category, status and pagination',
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

    final page = await ProductRepository(api).fetch(
      page: 2,
      limit: 10,
      search: '  PARA  ',
      categoryId: 3,
      isActive: false,
    );

    expect(captured.url.path, '/api/v1/products');
    expect(captured.url.queryParameters, {
      'page': '2',
      'limit': '10',
      'search': 'PARA',
      'categoryId': '3',
      'isActive': 'false',
    });
    expect(page.items.single.productCode, 'PARA-500');
  });

  test('fetches a product detail from its id route', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_productJson()), 200);
    });
    addTearDown(api.close);

    final product = await ProductRepository(api).fetchById('product-1');

    expect(captured.method, 'GET');
    expect(captured.url.path, '/api/v1/products/product-1');
    expect(product.barcodes.single.barcode, '8990000000001');
  });

  test('fetches category, unit and supplier options from existing APIs',
      () async {
    final paths = <String>[];
    final api = _api((request) async {
      paths.add(request.url.path);
      switch (request.url.path) {
        case '/api/v1/categories':
          return http.Response(
            jsonEncode({
              'data': [_categoryJson()],
              'total': 1,
              'page': 1,
              'limit': 100,
            }),
            200,
          );
        case '/api/v1/units':
          return http.Response(
            jsonEncode({
              'data': [_unitJson()],
              'total': 1,
              'page': 1,
              'limit': 100,
            }),
            200,
          );
        case '/api/v1/suppliers':
          return http.Response(
            jsonEncode({
              'data': [_supplierJson()],
              'total': 1,
              'page': 1,
              'limit': 100,
            }),
            200,
          );
        default:
          return http.Response('{"message":"Unexpected request"}', 404);
      }
    });
    addTearDown(api.close);

    final options = await ProductRepository(api).fetchFormOptions();

    expect(paths.toSet(), {
      '/api/v1/categories',
      '/api/v1/units',
      '/api/v1/suppliers',
    });
    expect(options.categories.single.name, 'Obat Bebas');
    expect(options.units.single.name, 'Tablet');
    expect(options.suppliers.single.name, 'PT Farmasi');
  });

  test('create sends only supported DTO values and barcode list', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_productJson()), 201);
    });
    addTearDown(api.close);

    await ProductRepository(api).create(
      categoryId: 1,
      baseUnitId: 2,
      supplierId: 3,
      name: 'Paracetamol 500 mg',
      productCode: 'PARA-500',
      brand: 'Generik',
      description: 'Pereda nyeri',
      purchasePrice: 5250.5,
      sellingPrice: 7000,
      minimumStock: 5,
      stock: 20,
      medicineType: 'OBAT_BEBAS',
      requiresPrescription: false,
      barcodes: ['8990000000001'],
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/v1/products');
    expect(jsonDecode(captured.body), {
      'categoryId': 1,
      'supplierId': 3,
      'name': 'Paracetamol 500 mg',
      'productCode': 'PARA-500',
      'brand': 'Generik',
      'description': 'Pereda nyeri',
      'purchasePrice': 5250.5,
      'sellingPrice': 7000,
      'minimumStock': 5,
      'stock': 20,
      'baseUnitId': 2,
      'medicineType': 'OBAT_BEBAS',
      'requiresPrescription': false,
      'barcodes': [
        {'barcode': '8990000000001'},
      ],
    });
  });

  test('update omits stock and updates current product fields', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_productJson()), 200);
    });
    addTearDown(api.close);

    await ProductRepository(api).update(
      id: 'product-1',
      categoryId: 1,
      baseUnitId: 2,
      supplierId: null,
      name: 'Paracetamol 500 mg',
      productCode: 'PARA-500',
      purchasePrice: 5250.5,
      sellingPrice: 7000,
      minimumStock: 5,
      requiresPrescription: false,
      isActive: true,
      barcodes: [],
    );

    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(captured.method, 'PATCH');
    expect(captured.url.path, '/api/v1/products/product-1');
    expect(body['supplierId'], isNull);
    expect(body['barcodes'], isEmpty);
    expect(body.containsKey('stock'), isFalse);
    expect(body.containsKey('productUnits'), isFalse);
  });

  test('status and deactivation use their supported endpoints', () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode(_productJson(isActive: false)),
        200,
      );
    });
    addTearDown(api.close);
    final repository = ProductRepository(api);

    await repository.setActive(id: 'product-1', isActive: true);
    await repository.deactivate('product-1');

    expect(requests[0].method, 'PATCH');
    expect(requests[0].url.path, '/api/v1/products/product-1');
    expect(jsonDecode(requests[0].body), {'isActive': true});
    expect(requests[1].method, 'DELETE');
  });

  test('maps invalid response and backend errors', () async {
    final invalidApi = _api(
      (_) async => http.Response('{"data":[]}', 200),
    );
    addTearDown(invalidApi.close);
    await expectLater(
      ProductRepository(invalidApi).fetch(page: 1, limit: 10),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.invalidResponse,
        ),
      ),
    );

    final errorApi = _api(
      (_) async =>
          http.Response('{"message":"Product code already exists"}', 409),
    );
    addTearDown(errorApi.close);
    await expectLater(
      ProductRepository(errorApi).deactivate('product-1'),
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

Map<String, Object?> _categoryJson() => {
      'id': 1,
      'name': 'Obat Bebas',
      'description': 'Obat tanpa resep',
      'isActive': true,
      'createdAt': '2026-11-29T08:00:00.000Z',
      'updatedAt': '2026-11-29T08:30:00.000Z',
    };

Map<String, Object?> _unitJson({int id = 2, String name = 'Tablet'}) => {
      'id': id,
      'name': name,
      'symbol': 'tab',
      'isActive': true,
      'createdAt': '2026-11-29T08:00:00.000Z',
      'updatedAt': '2026-11-29T08:30:00.000Z',
    };

Map<String, Object?> _supplierJson() => {
      'id': 3,
      'name': 'PT Farmasi',
      'phone': '021-12345',
      'email': 'sales@farmasi.test',
      'address': 'Jakarta',
      'contactPerson': 'Rina',
      'notes': null,
      'isActive': true,
      'createdAt': '2026-11-29T08:00:00.000Z',
      'updatedAt': '2026-11-29T08:30:00.000Z',
    };

Map<String, Object?> _productJson({bool isActive = true}) => {
      'id': 'product-1',
      'categoryId': 1,
      'category': _categoryJson(),
      'supplierId': 3,
      'supplier': _supplierJson(),
      'name': 'Paracetamol 500 mg',
      'productCode': 'PARA-500',
      'brand': 'Generik',
      'description': 'Pereda nyeri',
      'purchasePrice': '5250.50',
      'sellingPrice': 7000,
      'minimumStock': 5,
      'stock': 20,
      'baseUnitId': 2,
      'baseUnit': _unitJson(),
      'medicineType': 'OBAT_BEBAS',
      'requiresPrescription': false,
      'isActive': isActive,
      'barcodes': [
        {
          'id': 1,
          'productId': 'product-1',
          'barcode': '8990000000001',
          'createdAt': '2026-11-29T08:00:00.000Z',
        },
      ],
      'productUnits': [
        {
          'unitId': 4,
          'unit': _unitJson(id: 4, name: 'Strip'),
          'conversionFactor': '10.00',
          'sellingPrice': '60000.00',
          'isDefault': false,
        },
      ],
      'createdAt': '2026-11-29T08:00:00.000Z',
      'updatedAt': '2026-11-29T08:30:00.000Z',
    };
