import 'dart:convert';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/users/presentation/users_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('UsersPage blocks non-owner access', (tester) async {
    final api = _api((_) async => http.Response('{}', 200));
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UsersPage(apiClient: api, currentUserId: 'u-1', canManage: false),
        ),
      ),
    );

    expect(find.text('Akses Dibatasi'), findsOneWidget);
  });

  testWidgets('UsersPage lists users and creates a new user for OWNER',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, Object?>? createdBody;
    final api = _api((request) async {
      if (request.method == 'POST' && request.url.path == '/api/v1/users') {
        createdBody = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(
          jsonEncode({
            'id': 'u-new',
            'username': createdBody!['username'],
            'fullName': createdBody!['fullName'],
            'role': createdBody!['role'],
            'isActive': true,
            'createdAt': '2026-12-19T00:00:00.000Z',
            'updatedAt': '2026-12-19T00:00:00.000Z',
          }),
          201,
        );
      }
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 'u-owner',
              'username': 'owner',
              'fullName': 'Pemilik Apotek',
              'role': 'OWNER',
              'isActive': true,
              'createdAt': '2026-12-01T00:00:00.000Z',
              'updatedAt': '2026-12-01T00:00:00.000Z',
            },
          ],
          'meta': {'total': 1, 'page': 1, 'limit': 15, 'totalPages': 1},
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UsersPage(apiClient: api, currentUserId: 'u-owner', canManage: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengelolaan Pengguna'), findsOneWidget);
    expect(find.text('Pemilik Apotek'), findsOneWidget);

    await tester.tap(find.text('Tambah Pengguna'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Username'), 'kasir2');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nama Lengkap'), 'Kasir Dua');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'password123');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(createdBody?['username'], 'kasir2');
    expect(createdBody?['fullName'], 'Kasir Dua');
    expect(createdBody?['role'], 'PEGAWAI');
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
    accessTokenProvider: () async => 'token',
  );
}
