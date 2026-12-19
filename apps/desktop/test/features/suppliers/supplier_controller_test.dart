import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/suppliers/application/supplier_controller.dart';
import 'package:apotek_desktop/features/suppliers/data/supplier_repository.dart';
import 'package:apotek_desktop/features/suppliers/models/supplier.dart';

void main() {
  test('loads suppliers and filters current page by status', () async {
    final api = _api((_) async => http.Response(
          jsonEncode({
            'data': [_supplierJson(), _supplierJson(id: 8, isActive: false)],
            'total': 2,
            'page': 1,
            'limit': 10,
          }),
          200,
        ));
    addTearDown(api.close);
    final controller = SupplierController(
      repository: SupplierRepository(api),
    );
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items, hasLength(2));
    controller.setStatusFilter(SupplierStatusFilter.inactive);
    expect(controller.filteredItems.single.id, 8);
  });

  test('search resets pagination and maps server error to state', () async {
    final requests = <http.Request>[];
    final api = _api((request) async {
      requests.add(request);
      if (request.url.queryParameters['search'] != null) {
        return http.Response('{"message":"Backend tidak tersedia"}', 503);
      }
      return http.Response(
        '{"data":[],"total":20,"page":2,"limit":10}',
        200,
      );
    });
    addTearDown(api.close);
    final controller = SupplierController(
      repository: SupplierRepository(api),
    );
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.page, 2);
    await controller.setSearch('supplier');
    expect(requests.last.url.queryParameters['page'], '1');
    expect(controller.errorMessage, contains('gangguan'));
    expect(controller.isLoading, isFalse);
  });

  test('creates supplier then refreshes data', () async {
    final methods = <String>[];
    final api = _api((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (request.method == 'POST') {
        return http.Response(jsonEncode(_supplierJson()), 201);
      }
      return http.Response(
        jsonEncode({
          'data': [_supplierJson()],
          'total': 1,
          'page': 1,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);
    final controller = SupplierController(
      repository: SupplierRepository(api),
    );
    addTearDown(controller.dispose);

    expect(
      await controller.create(name: 'PT Farmasi Sejahtera'),
      isTrue,
    );
    expect(methods, ['POST /api/v1/suppliers', 'GET /api/v1/suppliers']);
    expect(controller.items.single.name, 'PT Farmasi Sejahtera');
  });

  test('supports supplier activation and delete deactivation', () async {
    final methods = <String>[];
    final api = _api((request) async {
      methods.add('${request.method} ${request.url.path}');
      if (request.method == 'GET') {
        return http.Response(
          '{"data":[],"total":0,"page":1,"limit":10}',
          200,
        );
      }
      return http.Response(jsonEncode(_supplierJson()), 200);
    });
    addTearDown(api.close);
    final controller = SupplierController(
      repository: SupplierRepository(api),
    );
    addTearDown(controller.dispose);
    await controller.fetch();
    final supplier = _supplierFromJson(isActive: false);

    expect(
      await controller.updateSupplier(
        supplier: supplier,
        name: supplier.name,
        isActive: true,
      ),
      isTrue,
    );
    expect(await controller.deactivateSupplier(supplier), isTrue);
    expect(methods, contains('PATCH /api/v1/suppliers/7'));
    expect(methods, contains('DELETE /api/v1/suppliers/7'));
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}

Map<String, Object?> _supplierJson({
  int id = 7,
  bool isActive = true,
}) =>
    {
      'id': id,
      'name': 'PT Farmasi Sejahtera',
      'phone': '021-12345',
      'email': 'sales@farmasi.test',
      'address': 'Jakarta',
      'contactPerson': 'Rina',
      'notes': null,
      'isActive': isActive,
      'createdAt': null,
      'updatedAt': null,
    };

Supplier _supplierFromJson({required bool isActive}) {
  return Supplier.fromJson(_supplierJson(isActive: isActive));
}
