import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/products/application/product_controller.dart';
import 'package:apotek_desktop/features/products/data/product_repository.dart';

void main() {
  test('fetches products with server category and status filters', () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'data': [_productJson()],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);
    final controller = ProductController(
      repository: ProductRepository(api),
    );
    addTearDown(controller.dispose);

    await controller.fetch();
    await controller.setCategory(1);
    await controller.setStatusFilter(ProductStatusFilter.inactive);

    expect(controller.items.single.name, 'Paracetamol 500 mg');
    expect(requests[1].url.queryParameters['categoryId'], '1');
    expect(requests[2].url.queryParameters['isActive'], 'false');
    expect(controller.total, 1);
  });

  test('loads form options and retains loading/error state on failure',
      () async {
    var fail = false;
    final api = _api((request) async {
      if (fail) {
        return http.Response('{"message":"Options unavailable"}', 503);
      }
      return http.Response(
        jsonEncode(
          {
            'data': [
              switch (request.url.path) {
                '/api/v1/categories' => _categoryJson(),
                '/api/v1/units' => _unitJson(),
                _ => _supplierJson(),
              },
            ],
            'total': 1,
            'page': 1,
            'limit': 100,
          },
        ),
        200,
      );
    });
    addTearDown(api.close);
    final controller = ProductController(
      repository: ProductRepository(api),
    );
    addTearDown(controller.dispose);

    await controller.loadOptions();
    expect(controller.options?.categories.single.name, 'Obat Bebas');
    expect(controller.isLoadingOptions, isFalse);

    fail = true;
    await controller.loadOptions(retry: true);
    expect(controller.optionsError, isNotNull);
    expect(controller.isLoadingOptions, isFalse);
  });

  test('create and update refresh the current product list', () async {
    final methods = <String>[];
    final api = _api((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (request.method == 'POST' || request.method == 'PATCH') {
        return http.Response(jsonEncode(_productJson()), 200);
      }
      return http.Response(
        jsonEncode({
          'data': [_productJson()],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);
    final controller = ProductController(
      repository: ProductRepository(api),
    );
    addTearDown(controller.dispose);
    await controller.fetch();
    final product = controller.items.single;

    expect(
      await controller.create(
        categoryId: 1,
        baseUnitId: 2,
        name: product.name,
        productCode: product.productCode,
        purchasePrice: product.purchasePrice,
        sellingPrice: product.sellingPrice,
        minimumStock: product.minimumStock,
        stock: product.stock,
        requiresPrescription: false,
        barcodes: [],
      ),
      isTrue,
    );
    expect(
      await controller.updateProduct(
        product: product,
        categoryId: 1,
        baseUnitId: 2,
        supplierId: null,
        name: product.name,
        productCode: product.productCode,
        purchasePrice: product.purchasePrice,
        sellingPrice: product.sellingPrice,
        minimumStock: product.minimumStock,
        requiresPrescription: false,
        barcodes: [],
      ),
      isTrue,
    );
    expect(methods, contains('POST /api/v1/products'));
    expect(methods, contains('PATCH /api/v1/products/product-1'));
    expect(controller.items.single.name, product.name);
  });

  test('supports activation and deactivation and exposes API errors', () async {
    final methods = <String>[];
    var failDeactivate = false;
    final api = _api((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (failDeactivate && request.method == 'DELETE') {
        return http.Response('{"message":"Cannot deactivate"}', 409);
      }
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': [_productJson()],
            'total': 1,
            'page': 1,
            'limit': 10,
          }),
          200,
        );
      }
      return http.Response(jsonEncode(_productJson(isActive: false)), 200);
    });
    addTearDown(api.close);
    final controller = ProductController(
      repository: ProductRepository(api),
    );
    addTearDown(controller.dispose);
    await controller.fetch();
    final product = controller.items.single;

    expect(await controller.setActive(product, isActive: true), isTrue);
    failDeactivate = true;
    expect(await controller.deactivate(product), isFalse);
    expect(controller.errorMessage, 'Cannot deactivate');
    expect(methods, contains('DELETE /api/v1/products/product-1'));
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
      'createdAt': null,
      'updatedAt': null,
    };

Map<String, Object?> _unitJson() => {
      'id': 2,
      'name': 'Tablet',
      'symbol': 'tab',
      'isActive': true,
      'createdAt': null,
      'updatedAt': null,
    };

Map<String, Object?> _supplierJson() => {
      'id': 3,
      'name': 'PT Farmasi',
      'phone': null,
      'email': null,
      'address': null,
      'contactPerson': null,
      'notes': null,
      'isActive': true,
      'createdAt': null,
      'updatedAt': null,
    };

Map<String, Object?> _productJson({bool isActive = true}) => {
      'id': 'product-1',
      'category': _categoryJson(),
      'supplier': null,
      'name': 'Paracetamol 500 mg',
      'productCode': 'PARA-500',
      'brand': null,
      'description': null,
      'purchasePrice': '5000.00',
      'sellingPrice': 7000,
      'minimumStock': 5,
      'stock': 20,
      'baseUnit': _unitJson(),
      'medicineType': null,
      'requiresPrescription': false,
      'isActive': isActive,
      'barcodes': [],
      'productUnits': [],
      'createdAt': null,
      'updatedAt': null,
    };
