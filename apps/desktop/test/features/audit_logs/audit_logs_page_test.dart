import 'dart:convert';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/features/audit_logs/presentation/audit_logs_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('AuditLogsPage blocks non-owner access', (tester) async {
    final api = _api((_) async => http.Response('{}', 200));
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AuditLogsPage(apiClient: api, canView: false)),
      ),
    );

    expect(find.text('Akses Dibatasi'), findsOneWidget);
  });

  testWidgets('AuditLogsPage lists logs and shows detail dialog for OWNER',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _api((_) async {
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 'log-1',
              'userId': 'u-owner',
              'user': {
                'id': 'u-owner',
                'username': 'owner',
                'fullName': 'Pemilik',
                'role': 'OWNER',
              },
              'action': 'CREATE_USER',
              'entity': 'User',
              'entityId': 'u-2',
              'oldData': null,
              'newData': {'username': 'kasir2'},
              'ipAddress': '127.0.0.1',
              'createdAt': '2026-12-19T10:00:00.000Z',
            },
          ],
          'meta': {'total': 1, 'page': 1, 'limit': 20, 'totalPages': 1},
        }),
        200,
      );
    });
    addTearDown(api.close);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AuditLogsPage(apiClient: api, canView: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Audit Log Aktivitas'), findsOneWidget);
    expect(find.text('CREATE_USER'), findsOneWidget);

    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Audit · CREATE_USER'), findsOneWidget);
    expect(find.textContaining('kasir2'), findsOneWidget);
  });
}

ApiClient _api(Future<http.Response> Function(http.Request) handler) {
  return ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient(handler),
    accessTokenProvider: () async => 'token',
  );
}
