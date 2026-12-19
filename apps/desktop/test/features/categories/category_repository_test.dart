import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/categories/data/category_repository.dart';

void main() {
  final config = ApiConfig(baseUrl: ApiConfig.developmentBaseUrl);

  test('fetch parses category list and sends search and pagination', () async {
    late http.Request capturedRequest;
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'name': 'Obat Bebas',
                'description': 'Obat tanpa resep',
                'isActive': true,
                'createdAt': '2026-11-29T08:00:00.000Z',
                'updatedAt': '2026-11-29T08:30:00.000Z',
              },
            ],
            'total': 1,
            'page': 2,
            'limit': 10,
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    final page =
        await CategoryRepository(api).fetch(page: 2, limit: 10, search: 'Obat');

    expect(capturedRequest.url.path, '/api/v1/categories');
    expect(capturedRequest.url.queryParameters, {
      'page': '2',
      'limit': '10',
      'search': 'Obat',
    });
    expect(page.total, 1);
    expect(page.page, 2);
    expect(page.items.single.name, 'Obat Bebas');
    expect(page.items.single.isActive, isTrue);
  });

  test('create sends exact category DTO fields', () async {
    late http.Request capturedRequest;
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'id': 2,
            'name': 'Vitamin',
            'description': 'Suplementasi',
            'isActive': true,
            'createdAt': '2026-11-29T08:00:00.000Z',
            'updatedAt': '2026-11-29T08:00:00.000Z',
          }),
          201,
        );
      }),
    );
    addTearDown(api.close);

    final category = await CategoryRepository(api).create(
      name: 'Vitamin',
      description: 'Suplementasi',
    );

    expect(capturedRequest.method, 'POST');
    expect(capturedRequest.url.path, '/api/v1/categories');
    expect(jsonDecode(capturedRequest.body), {
      'name': 'Vitamin',
      'description': 'Suplementasi',
    });
    expect(category.id, 2);
  });

  test('update sends name, description, and isActive', () async {
    late http.Request capturedRequest;
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'id': 3,
            'name': 'Antibiotik',
            'description': null,
            'isActive': false,
            'createdAt': '2026-11-29T08:00:00.000Z',
            'updatedAt': '2026-11-29T09:00:00.000Z',
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    final category = await CategoryRepository(api).update(
      id: 3,
      name: 'Antibiotik',
      description: null,
      isActive: false,
    );

    expect(capturedRequest.method, 'PATCH');
    expect(capturedRequest.url.path, '/api/v1/categories/3');
    expect(jsonDecode(capturedRequest.body), {
      'name': 'Antibiotik',
      'description': null,
      'isActive': false,
    });
    expect(category.isActive, isFalse);
  });

  test('deactivate uses DELETE category endpoint', () async {
    late http.Request capturedRequest;
    final api = ApiClient(
      config: config,
      client: MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'id': 4,
            'name': 'Alat Kesehatan',
            'description': null,
            'isActive': false,
            'createdAt': '2026-11-29T08:00:00.000Z',
            'updatedAt': '2026-11-29T09:00:00.000Z',
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    final category = await CategoryRepository(api).deactivate(4);

    expect(capturedRequest.method, 'DELETE');
    expect(capturedRequest.url.path, '/api/v1/categories/4');
    expect(category.isActive, isFalse);
  });

  test('invalid category response is mapped consistently', () async {
    final api = ApiClient(
      config: config,
      client: MockClient(
        (_) async => http.Response(
          jsonEncode(
              {'data': 'not-a-list', 'total': 0, 'page': 1, 'limit': 10}),
          200,
        ),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      CategoryRepository(api).fetch(page: 1, limit: 10),
      throwsA(
        isA<ApiException>().having(
          (error) => error.kind,
          'kind',
          ApiExceptionKind.invalidResponse,
        ),
      ),
    );
  });
}
