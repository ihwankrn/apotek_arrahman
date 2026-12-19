import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/units/presentation/unit_page.dart';

void main() {
  testWidgets('shows loading then empty state from backend response',
      (WidgetTester tester) async {
    final response = Completer<http.Response>();
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient((_) => response.future),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: UnitPage(apiClient: api))),
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    response.complete(
      http.Response(
        jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
        200,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada satuan'), findsOneWidget);
    expect(find.text('Tidak ada data'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unit form validates required name and symbol',
      (WidgetTester tester) async {
    final api = ApiClient(
      config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'data': [], 'total': 0, 'page': 1, 'limit': 10}),
          200,
        ),
      ),
    );
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: UnitPage(apiClient: api))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Satuan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah').last);
    await tester.pumpAndSettle();

    expect(find.text('Nama satuan wajib diisi.'), findsOneWidget);
    expect(find.text('Simbol satuan wajib diisi.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
