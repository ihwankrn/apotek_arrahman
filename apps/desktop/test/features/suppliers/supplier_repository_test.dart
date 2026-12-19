import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/suppliers/data/supplier_repository.dart';
import 'package:apotek_desktop/features/suppliers/models/supplier.dart';

void main() {
  test('parses supplier fields and paginated response', () {
    final page = SupplierPage.fromJson({
      'data': [_supplierJson()],
      'total': 1,
      'page': 1,
      'limit': 10,
    });

    expect(page.total, 1);
    expect(page.items.single.name, 'PT Farmasi Sejahtera');
    expect(page.items.single.contactPerson, 'Rina');
    expect(page.items.single.updatedAt, DateTime.utc(2026, 11, 29, 8));
  });

  test('rejects invalid supplier response shapes', () {
    expect(
      () => Supplier.fromJson({'id': '1', 'name': 'Invalid'}),
      throwsFormatException,
    );
    expect(
      () => SupplierPage.fromJson({'data': [], 'total': '1'}),
      throwsFormatException,
    );
  });

  test('fetch sends backend-supported search and pagination', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'data': [_supplierJson()],
          'total': 1,
          'page': 2,
          'limit': 10,
        }),
        200,
      );
    });
    addTearDown(api.close);

    final result = await SupplierRepository(api).fetch(
      page: 2,
      limit: 10,
      search: '  farmasi  ',
    );

    expect(captured.method, 'GET');
    expect(captured.url.path, '/api/v1/suppliers');
    expect(captured.url.queryParameters, {
      'page': '2',
      'limit': '10',
      'search': 'farmasi',
    });
    expect(result.items.single.email, 'sales@farmasi.test');
  });

  test('create sends exact supplier DTO fields', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_supplierJson()), 201);
    });
    addTearDown(api.close);

    await SupplierRepository(api).create(
      name: 'PT Farmasi Sejahtera',
      phone: '021-12345',
      email: 'sales@farmasi.test',
      address: 'Jakarta',
      contactPerson: 'Rina',
      notes: 'Pengiriman rutin',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/v1/suppliers');
    expect(jsonDecode(captured.body), {
      'name': 'PT Farmasi Sejahtera',
      'phone': '021-12345',
      'email': 'sales@farmasi.test',
      'address': 'Jakarta',
      'contactPerson': 'Rina',
      'notes': 'Pengiriman rutin',
    });
  });

  test('update sends active state and supplier fields', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_supplierJson()), 200);
    });
    addTearDown(api.close);

    await SupplierRepository(api).update(
      id: 7,
      name: 'PT Farmasi Sejahtera',
      phone: null,
      email: null,
      address: null,
      contactPerson: null,
      notes: null,
      isActive: true,
    );

    expect(captured.method, 'PATCH');
    expect(captured.url.path, '/api/v1/suppliers/7');
    expect(jsonDecode(captured.body), {
      'name': 'PT Farmasi Sejahtera',
      'phone': null,
      'email': null,
      'address': null,
      'contactPerson': null,
      'notes': null,
      'isActive': true,
    });
  });

  test('deactivate uses DELETE endpoint', () async {
    late http.Request captured;
    final api = _api((request) async {
      captured = request;
      return http.Response(jsonEncode(_supplierJson(isActive: false)), 200);
    });
    addTearDown(api.close);

    final result = await SupplierRepository(api).deactivate(7);

    expect(captured.method, 'DELETE');
    expect(captured.url.path, '/api/v1/suppliers/7');
    expect(result.isActive, isFalse);
  });

  test('invalid list and server error are surfaced as API exceptions',
      () async {
    final invalidApi = _api(
      (_) async => http.Response('{"data":[]}', 200),
    );
    addTearDown(invalidApi.close);
    await expectLater(
      SupplierRepository(invalidApi).fetch(page: 1, limit: 10),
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
          http.Response('{"message":"Supplier sedang digunakan"}', 409),
    );
    addTearDown(errorApi.close);
    await expectLater(
      SupplierRepository(errorApi).deactivate(7),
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

Map<String, Object?> _supplierJson({bool isActive = true}) => {
      'id': 7,
      'name': 'PT Farmasi Sejahtera',
      'phone': '021-12345',
      'email': 'sales@farmasi.test',
      'address': 'Jakarta',
      'contactPerson': 'Rina',
      'notes': 'Pengiriman rutin',
      'isActive': isActive,
      'createdAt': '2026-11-29T08:00:00.000Z',
      'updatedAt': '2026-11-29T08:00:00.000Z',
    };
