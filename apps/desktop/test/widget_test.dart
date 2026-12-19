import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:apotek_desktop/core/networking/api_client.dart';
import 'package:apotek_desktop/core/networking/api_config.dart';
import 'package:apotek_desktop/core/routing/app_router.dart';
import 'package:apotek_desktop/features/auth/application/auth_controller.dart';
import 'package:apotek_desktop/features/auth/data/auth_service.dart';
import 'package:apotek_desktop/features/auth/data/auth_session_store.dart';
import 'package:apotek_desktop/features/auth/models/authenticated_user.dart';
import 'package:apotek_desktop/main.dart';

void main() {
  testWidgets('Dashboard shows pharmacy operations and fits compact width',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    final router = harness.router;
    addTearDown(router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: ApotekDesktopApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Omzet Hari Ini'), findsOneWidget);
    expect(find.text('Transaksi Hari Ini'), findsOneWidget);
    expect(find.text('Produk Terjual'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsWidgets);
    expect(find.text('Penjualan 7 Hari Terakhir'), findsOneWidget);
    expect(find.text('DATA LIVE'), findsOneWidget);
    expect(find.text('INV-2026-001'), findsOneWidget);
    expect(find.text('Produk Terlaris'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(800, 1000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    final router = harness.router;
    addTearDown(router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: ApotekDesktopApp(router: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey('Master Data-false')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('nav-/master-data/categories')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Kelola klasifikasi obat dan produk apotek.'),
      findsOneWidget,
    );
    expect(find.text('Penjualan 7 Hari Terakhir'), findsNothing);
    expect(
      router.routeInformationProvider.value.uri.path,
      '/master-data/categories',
    );

    tester.view.physicalSize = const Size(800, 900);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Buka navigasi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Buka navigasi'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Unauthenticated routes redirect to login and login opens dashboard',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: false);
    final router = harness.router;
    addTearDown(router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: router)),
    );
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(find.text('Selamat datang'), findsOneWidget);

    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextFormField).at(0), 'operator');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/dashboard');
    expect(find.text('Omzet Hari Ini'), findsOneWidget);
    expect(harness.authController.user?.fullName, 'Operator Apotek');
  });

  testWidgets('Authenticated users are redirected away from login',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(
      authenticated: true,
      initialLocation: '/login',
    );
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();

    expect(
        harness.router.routeInformationProvider.value.uri.path, '/dashboard');
    expect(find.text('Omzet Hari Ini'), findsOneWidget);
  });

  testWidgets('Satuan sidebar route opens unit management page',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('Master Data-false')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/master-data/units')));
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/master-data/units',
    );
    expect(find.text('Satuan Barang'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('tab'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Supplier sidebar route opens supplier management page',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('Master Data-false')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/master-data/suppliers')));
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/master-data/suppliers',
    );
    expect(find.text('Supplier'), findsWidgets);
    expect(find.text('PT Farmasi Sejahtera'), findsOneWidget);
    expect(find.text('sales@farmasi.test'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Produk sidebar route opens product catalog from backend',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('Master Data-false')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/master-data/products')));
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/master-data/products',
    );
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);

    tester.view.physicalSize = const Size(700, 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Detail Paracetamol 500 mg'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Produk'), findsOneWidget);
    expect(find.text('8990000000001'), findsOneWidget);
    expect(find.text('Rp 7.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stok Barang route displays backend inventory and stock actions',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('Inventaris-false')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/inventory/stock')));
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/inventory/stock',
    );
    expect(find.text('Inventory & Stok Barang'), findsOneWidget);
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    expect(find.text('Stok Aman'), findsOneWidget);
    expect(find.text('Stok Masuk'), findsOneWidget);
    expect(find.text('Stok Keluar'), findsOneWidget);
    expect(find.text('Stok Opname'), findsWidgets);
    expect(find.text('Riwayat Mutasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pembelian sidebar route opens purchase management page',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('Pembelian-false')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/purchases/history')));
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/purchases/history',
    );
    expect(find.text('Manajemen Pembelian'), findsOneWidget);
    expect(find.text('Buat Pembelian Baru'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kasir / POS sidebar route opens POS page',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    addTearDown(harness.router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: harness.router)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('Penjualan-false')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-/sales/pos')));
    await tester.pumpAndSettle();

    expect(
      harness.router.routeInformationProvider.value.uri.path,
      '/sales/pos',
    );
    expect(find.text('Kasir / Point of Sale'), findsOneWidget);
    expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('401 expiry and profile logout return to login',
      (WidgetTester tester) async {
    final harness = await _createAuthHarness(authenticated: true);
    final router = harness.router;
    addTearDown(router.dispose);
    addTearDown(harness.apiClient.close);
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(child: ApotekDesktopApp(router: router)),
    );
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/dashboard');

    await harness.authController.handleUnauthorized();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(
      find.text(
          'Sesi login tidak valid atau telah berakhir. Silakan login kembali.'),
      findsOneWidget,
    );

    await harness.authController.login(
      username: 'operator',
      password: 'secret',
    );
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/dashboard');

    await tester.tap(find.byTooltip('Profil pengguna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(harness.authController.isAuthenticated, isFalse);
  });
}

Future<_AuthHarness> _createAuthHarness({
  required bool authenticated,
  String initialLocation = '/dashboard',
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = AuthSessionStore();
  if (authenticated) {
    await store.saveSession(
      accessToken: 'test-access-token',
      user: const AuthenticatedUser(
        id: 'user-id',
        username: 'operator',
        fullName: 'Operator Apotek',
        role: 'OWNER',
        permissions: [],
      ),
    );
  }

  late final AuthController controller;
  final client = ApiClient(
    config: ApiConfig(baseUrl: ApiConfig.developmentBaseUrl),
    client: MockClient((request) async {
      if (request.url.path == '/api/v1/auth/login') {
        return http.Response(
          '{"accessToken":"test-access-token","user":{"id":"user-id","username":"operator","fullName":"Operator Apotek","role":"OWNER","permissions":[]}}',
          201,
        );
      }
      if (request.url.path == '/api/v1/auth/logout') {
        return http.Response('{"message":"Logout success"}', 200);
      }
      if (request.url.path == '/api/v1/categories') {
        return http.Response(
          '{"data":[{"id":1,"name":"Obat Bebas","description":"Obat tanpa resep","isActive":true,"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"}],"total":1,"page":1,"limit":10}',
          200,
        );
      }
      if (request.url.path == '/api/v1/units') {
        return http.Response(
          '{"data":[{"id":1,"name":"Tablet","symbol":"tab","isActive":true,"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"}],"total":1,"page":1,"limit":10}',
          200,
        );
      }
      if (request.url.path == '/api/v1/suppliers') {
        return http.Response(
          '{"data":[{"id":1,"name":"PT Farmasi Sejahtera","phone":"021-12345","email":"sales@farmasi.test","address":"Jakarta","contactPerson":"Rina","notes":null,"isActive":true,"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"}],"total":1,"page":1,"limit":10}',
          200,
        );
      }
      if (request.url.path == '/api/v1/products') {
        return http.Response(
          '{"data":[{"id":"product-1","categoryId":1,"category":{"id":1,"name":"Obat Bebas","description":"Obat tanpa resep","isActive":true,"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"},"supplierId":1,"supplier":{"id":1,"name":"PT Farmasi Sejahtera","phone":"021-12345","email":"sales@farmasi.test","address":"Jakarta","contactPerson":"Rina","notes":null,"isActive":true,"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"},"name":"Paracetamol 500 mg","productCode":"PARA-500","brand":"Generik","description":"Pereda nyeri","purchasePrice":"5000.00","sellingPrice":"7000.00","minimumStock":5,"stock":20,"baseUnitId":1,"baseUnit":{"id":1,"name":"Tablet","symbol":"tab","isActive":true,"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"},"medicineType":"OBAT_BEBAS","requiresPrescription":false,"isActive":true,"barcodes":[{"id":1,"productId":"product-1","barcode":"8990000000001","createdAt":"2026-11-29T08:00:00.000Z"}],"productUnits":[],"createdAt":"2026-11-29T08:00:00.000Z","updatedAt":"2026-11-29T08:30:00.000Z"}],"total":1,"page":1,"limit":10}',
          200,
        );
      }
      if (request.url.path == '/api/v1/sales/reports/summary') {
        return http.Response(
          '{"totalRevenue":14000,"transactionCount":1,"averageTransaction":14000,"paymentMethodBreakdown":[{"paymentMethod":"CASH","count":1,"totalAmount":14000}],"topProducts":[{"productId":"product-1","productName":"Paracetamol 500 mg","productCode":"PARA-500","totalQuantity":2,"totalRevenue":14000}],"trend":[{"period":"2026-12-19","count":1,"totalAmount":14000}]}',
          200,
        );
      }
      if (request.url.path == '/api/v1/sales') {
        return http.Response(
          '{"data":[{"id":"sale-1","invoiceNumber":"INV-2026-001","totalAmount":"14000.00","paidAmount":"20000.00","changeAmount":"6000.00","paymentMethod":"CASH","status":"COMPLETED","userId":"user-id","user":{"id":"user-id","username":"operator","fullName":"Operator Apotek"},"items":[{"id":"item-1","saleId":"sale-1","productId":"product-1","productName":"Paracetamol 500 mg","productCode":"PARA-500","quantity":2,"sellingPrice":"7000.00","subtotal":"14000.00"}],"createdAt":"2026-12-19T08:00:00.000Z","updatedAt":"2026-12-19T08:00:00.000Z"}],"total":1,"page":1,"limit":10}',
          200,
        );
      }
      return http.Response('{"message":"Unexpected request"}', 404);
    }),
    accessTokenProvider: () async => store.accessToken,
    onUnauthorized: () => controller.handleUnauthorized(),
  );
  controller = AuthController(
    authService: AuthService(apiClient: client, sessionStore: store),
    sessionStore: store,
  );
  await controller.restoreSession();
  final router = createAppRouter(
    initialLocation: initialLocation,
    authController: controller,
    apiClient: client,
  );
  return _AuthHarness(
    router: router,
    apiClient: client,
    authController: controller,
  );
}

class _AuthHarness {
  const _AuthHarness({
    required this.router,
    required this.apiClient,
    required this.authController,
  });

  final GoRouter router;
  final ApiClient apiClient;
  final AuthController authController;
}
