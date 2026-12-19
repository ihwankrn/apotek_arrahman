import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/units/application/unit_controller.dart';
import 'package:apotek_desktop/features/units/data/unit_repository.dart';
import 'package:apotek_desktop/features/units/models/unit.dart' as unit_model;

void main() {
  test('loads and filters unit results', () async {
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'data': [
              {
                'id': 1,
                'name': 'Tablet',
                'symbol': 'tab',
                'isActive': true,
                'createdAt': null,
                'updatedAt': null,
              },
              {
                'id': 2,
                'name': 'Botol',
                'symbol': 'btl',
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
    final controller = UnitController(repository: UnitRepository(api));
    addTearDown(controller.dispose);

    await controller.fetch();
    expect(controller.items, hasLength(2));
    controller.setStatusFilter(UnitStatusFilter.inactive);
    expect(controller.filteredItems.single.name, 'Botol');
  });

  test('exposes loading and error states while fetching', () async {
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Backend unavailable'}),
          503,
        ),
      ),
    );
    addTearDown(api.close);
    final controller = UnitController(repository: UnitRepository(api));
    addTearDown(controller.dispose);

    final fetch = controller.fetch();
    expect(controller.isLoading, isTrue);
    await fetch;

    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, isNotEmpty);
    expect(controller.items, isEmpty);
  });

  test('supports activation through update and deactivation endpoint',
      () async {
    final methods = <String>[];
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient((request) async {
        methods.add('${request.method} ${request.url.path}');
        if (request.method == 'GET') {
          return http.Response(
            '{"data":[],"total":0,"page":1,"limit":10}',
            200,
          );
        }
        return http.Response(
          '{"id":1,"name":"Tablet","symbol":"tab","isActive":false,"createdAt":null,"updatedAt":null}',
          200,
        );
      }),
    );
    addTearDown(api.close);
    final controller = UnitController(repository: UnitRepository(api));
    addTearDown(controller.dispose);
    await controller.fetch();
    const unit = unit_model.Unit(
      id: 1,
      name: 'Tablet',
      symbol: 'tab',
      isActive: false,
      createdAt: null,
      updatedAt: null,
    );

    expect(
      await controller.updateUnit(
        unit: unit,
        name: unit.name,
        symbol: unit.symbol,
        isActive: true,
      ),
      isTrue,
    );
    expect(await controller.deactivateUnit(unit), isTrue);
    expect(methods, contains('PATCH /api/v1/units/1'));
    expect(methods, contains('DELETE /api/v1/units/1'));
  });
}
