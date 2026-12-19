import 'dart:convert';

import 'package:apotek_owner_mobile/core/network/api_client.dart';
import 'package:apotek_owner_mobile/features/monitoring/data/monitoring_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('products pages are loaded and low stock uses minimumStock boundary',
      () async {
    final requestedPages = <String>[];
    final client = _FakeHttpClient((request) async {
      requestedPages.add(request.url.queryParameters['page']!);
      final page = request.url.queryParameters['page'];
      final products = page == '1'
          ? [
              _product(id: '1', stock: 5, minimumStock: 5),
              _product(id: '2', stock: 6, minimumStock: 5),
            ]
          : [_product(id: '3', stock: 1, minimumStock: 2)];
      return http.Response(
        jsonEncode({
          'data': products,
          'total': 3,
          'page': int.parse(page!),
          'limit': 2,
        }),
        200,
      );
    });
    final repository = MonitoringRepository(
      ApiClient(
        baseUrl: 'http://localhost:3000/api/v1',
        accessTokenProvider: () async => 'token',
        client: client,
      ),
    );

    final products = await repository.products();

    expect(requestedPages, ['1', '2']);
    expect(products.where((product) => product.isLowStock).length, 2);
    expect(products[0].isLowStock, isTrue);
    expect(products[1].isLowStock, isFalse);
  });

  test('report request includes the full selected date-time range', () async {
    late http.Request captured;
    final repository = MonitoringRepository(
      ApiClient(
        baseUrl: 'http://localhost:3000/api/v1',
        accessTokenProvider: () async => 'token',
        client: _FakeHttpClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'totalRevenue': 0,
              'transactionCount': 0,
              'averageTransaction': 0,
              'paymentMethodBreakdown': [],
              'topProducts': [],
              'trend': [],
            }),
            200,
          );
        }),
      ),
    );
    final start = DateTime(2026, 6, 1);
    final end = DateTime(2026, 6, 7, 23, 59, 59, 999);

    await repository.report(start, end);

    expect(captured.url.path, '/api/v1/sales/reports/summary');
    expect(
      DateTime.parse(captured.url.queryParameters['startDate']!).toUtc(),
      start.toUtc(),
    );
    expect(
      DateTime.parse(captured.url.queryParameters['endDate']!).toUtc(),
      end.toUtc(),
    );
    expect(captured.url.queryParameters['groupBy'], 'day');
  });
}

Map<String, Object> _product({
  required String id,
  required num stock,
  required num minimumStock,
}) =>
    {
      'id': id,
      'name': 'Product $id',
      'productCode': 'P$id',
      'stock': stock,
      'minimumStock': minimumStock,
    };

class _FakeHttpClient extends http.BaseClient {
  _FakeHttpClient(this.handler);

  final Future<http.Response> Function(http.Request request) handler;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await handler(request as http.Request);
    return http.StreamedResponse(
      Stream.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}
