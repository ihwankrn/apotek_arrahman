import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/settings/presentation/settings_page.dart';

void main() {
  testWidgets('SettingsPage loads and updates pharmacy settings for OWNER',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, Object?>? patchBody;
    final api = _api((request) async {
      if (request.method == 'PATCH' &&
          request.url.path == '/api/v1/settings/pharmacy') {
        patchBody = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(jsonEncode(patchBody), 200);
      }
      return http.Response(
        jsonEncode({
          'pharmacyName': 'Apotek Arrahmanfarma',
          'address': '',
          'phone': '',
          'receiptFooter': 'Terima kasih atas kunjungan Anda',
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsPage(apiClient: api, canEdit: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan Apotek'), findsOneWidget);
    expect(find.text('Preview Header & Footer Struk'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Alamat Apotek'),
      'Jl. Diponegoro No. 15',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nomor Telepon'),
      '0812-3456-7890',
    );
    await tester.pumpAndSettle();

    expect(find.text('Jl. Diponegoro No. 15'), findsWidgets);
    expect(find.text('Telp: 0812-3456-7890'), findsOneWidget);

    await tester.tap(find.text('Simpan Pengaturan'));
    await tester.pumpAndSettle();

    expect(patchBody, {
      'pharmacyName': 'Apotek Arrahmanfarma',
      'address': 'Jl. Diponegoro No. 15',
      'phone': '0812-3456-7890',
      'receiptFooter': 'Terima kasih atas kunjungan Anda',
    });
    expect(find.text('Pengaturan apotek berhasil disimpan.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage is read-only for non-OWNER roles', (tester) async {
    final api = _api((request) async {
      return http.Response(
        jsonEncode({
          'pharmacyName': 'Apotek Arrahmanfarma',
          'address': 'Jl. Merdeka 1',
          'phone': '021-1234',
          'receiptFooter': 'Terima kasih',
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SettingsPage(apiClient: api, canEdit: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Hanya role OWNER yang dapat mengubah pengaturan apotek.'),
      findsOneWidget,
    );
    expect(find.text('Simpan Pengaturan'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
  );
}
