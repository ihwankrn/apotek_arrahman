import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/categories/application/category_controller.dart';
import 'package:apotek_desktop/features/categories/data/category_repository.dart';

void main() {
  test('controller fetches and filters categories on the loaded page',
      () async {
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'name': 'Obat Bebas',
                'description': null,
                'isActive': true,
                'createdAt': null,
                'updatedAt': null,
              },
              {
                'id': 2,
                'name': 'Obat Keras',
                'description': null,
                'isActive': false,
                'createdAt': null,
                'updatedAt': null,
              },
            ],
            'total': 2,
            'page': 1,
            'limit': 10,
          }),
          200,
        ),
      ),
    );
    addTearDown(api.close);
    final controller = CategoryController(repository: CategoryRepository(api));
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items, hasLength(2));
    expect(controller.total, 2);

    await controller.setStatusFilter(CategoryStatusFilter.active);
    expect(controller.filteredItems, hasLength(1));
    expect(controller.filteredItems.single.name, 'Obat Bebas');

    await controller.setStatusFilter(CategoryStatusFilter.inactive);
    expect(controller.filteredItems, hasLength(1));
    expect(controller.filteredItems.single.name, 'Obat Keras');
  });

  test('controller exposes HTTP and API errors', () async {
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          '{"statusCode":500,"message":"Server unavailable"}',
          500,
        ),
      ),
    );
    addTearDown(api.close);
    final controller = CategoryController(repository: CategoryRepository(api));
    addTearDown(controller.dispose);

    await controller.fetch();

    expect(controller.errorMessage, isNotEmpty);
    expect(controller.items, isEmpty);
  });
}
