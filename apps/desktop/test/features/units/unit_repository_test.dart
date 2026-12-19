import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/networking/api_exception.dart';
import 'package:apotek_desktop/features/units/data/unit_repository.dart';
import 'package:apotek_desktop/features/units/models/unit.dart';

void main() {
  final config = ApiConfig(baseUrl: ApiConfig.developmentBaseUrl);

  test('parses unit model and paginated response', () {
    final page = UnitPage.fromJson({
      'data': [
        {
          'id': 1,
          'name': 'Tablet',
          'symbol': 'tab',
          'isActive': true,
          'createdAt': '2026-11-29T08:00:00.000Z',
          'updatedAt': '2026-11-29T08:30:00.000Z',
        },
      ],
      'total': 1,
      'page': 1,
      'limit': 10,
    });

    expect(page.total, 1);
    expect(page.items.single.name, 'Tablet');
    expect(page.items.single.symbol, 'tab');
    expect(page.items.single.createdAt, isNotNull);
    expect(
      () => Unit.fromJson({'id': 'invalid', 'name': 'Tablet'}),
      throwsFormatException,
    );
  });

  test('fetch sends backend-supported pagination and search fields', () async {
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
                'name': 'Tablet',
                'symbol': 'tab',
                'isActive': true,
                'createdAt': null,
                'updatedAt': null,
              },
            ],
            'total': 11,
            'page': 2,
            'limit': 10,
          }),
          200,
        );
      }),
    );
    addTearDown(api.close);

    final page =
        await UnitRepository(api).fetch(page: 2, limit: 10, search: 'tab');

    expect(capturedRequest.url.path, '/api/v1/units');
    expect(capturedRequest.url.queryParameters, {
      'page': '2',
      'limit': '10',
      'search': 'tab',
    });
    expect(page.items.single.symbol, 'tab');
    expect(page.total, 11);
  });

  test('create sends only the Unit DTO fields', () async {
    late http.Request request;
    final api = ApiClient(
      config: config,
      client: MockClient((captured) async {
        request = captured;
        return http.Response(
          '{"id":2,"name":"Kapsul","symbol":"kaps","isActive":true,"createdAt":null,"updatedAt":null}',
          201,
        );
      }),
    );
    addTearDown(api.close);

    final unit =
        await UnitRepository(api).create(name: 'Kapsul', symbol: 'kaps');

    expect(request.method, 'POST');
    expect(request.url.path, '/api/v1/units');
    expect(jsonDecode(request.body), {'name': 'Kapsul', 'symbol': 'kaps'});
    expect(unit.name, 'Kapsul');
  });

  test('update sends name, symbol, and isActive', () async {
    late http.Request request;
    final api = ApiClient(
      config: config,
      client: MockClient((captured) async {
        request = captured;
        return http.Response(
          '{"id":3,"name":"Strip","symbol":"str","isActive":true,"createdAt":null,"updatedAt":null}',
          200,
        );
      }),
    );
    addTearDown(api.close);

    await UnitRepository(api).update(
      id: 3,
      name: 'Strip',
      symbol: 'str',
      isActive: true,
    );

    expect(request.method, 'PATCH');
    expect(request.url.path, '/api/v1/units/3');
    expect(jsonDecode(request.body), {
      'name': 'Strip',
      'symbol': 'str',
      'isActive': true,
    });
  });

  test('deactivate uses backend DELETE endpoint and parses returned unit',
      () async {
    late http.Request request;
    final api = ApiClient(
      config: config,
      client: MockClient((captured) async {
        request = captured;
        return http.Response(
          '{"id":4,"name":"Botol","symbol":"btl","isActive":false,"createdAt":null,"updatedAt":null}',
          200,
        );
      }),
    );
    addTearDown(api.close);

    final unit = await UnitRepository(api).deactivate(4);

    expect(request.method, 'DELETE');
    expect(request.url.path, '/api/v1/units/4');
    expect(unit.isActive, isFalse);
  });

  test('maps backend usage conflict and invalid response', () async {
    final conflictApi = ApiClient(
      config: config,
      client: MockClient(
        (_) async => http.Response(
          '{"statusCode":409,"message":"Unit is currently in use and cannot be deactivated"}',
          409,
        ),
      ),
    );
    addTearDown(conflictApi.close);

    await expectLater(
      UnitRepository(conflictApi).deactivate(1),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('currently in use'),
        ),
      ),
    );

    final invalidApi = ApiClient(
      config: config,
      client: MockClient(
        (_) async => http.Response(
          '{"data":"invalid","total":0,"page":1,"limit":10}',
          200,
        ),
      ),
    );
    addTearDown(invalidApi.close);
    await expectLater(
      UnitRepository(invalidApi).fetch(page: 1, limit: 10),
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
