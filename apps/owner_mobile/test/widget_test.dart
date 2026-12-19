import 'package:apotek_owner_mobile/core/storage/owner_session_store.dart';
import 'package:apotek_owner_mobile/features/auth/data/auth_repository.dart';
import 'package:apotek_owner_mobile/features/auth/models/owner_user.dart';
import 'package:apotek_owner_mobile/features/auth/presentation/auth_controller.dart';
import 'package:apotek_owner_mobile/features/monitoring/data/monitoring_repository.dart';
import 'package:apotek_owner_mobile/features/monitoring/models/monitoring_models.dart';
import 'package:apotek_owner_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Owner signs in and can open monitoring sections',
      (tester) async {
    final auth = OwnerAuthController(_FakeAuthGateway());
    await tester.pumpWidget(
      ApotekOwnerApp(
        auth: auth,
        monitoring: _FakeMonitoringGateway(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Owner Mobile'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('owner-username')),
      'owner',
    );
    await tester.enterText(
      find.byKey(const ValueKey('owner-password')),
      'secret',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan hari ini'), findsOneWidget);
    expect(find.text('Owner Apotek'), findsOneWidget);

    await tester.tap(find.text('Stok'));
    await tester.pumpAndSettle();
    expect(find.text('Monitoring Stok'), findsOneWidget);

    await tester.tap(find.text('Transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Transaksi'), findsOneWidget);

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan Penjualan'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('owner-logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Owner Mobile'), findsOneWidget);
  });
}

class _FakeAuthGateway implements OwnerAuthGateway {
  @override
  Future<void> clearLocalSession() async {}

  @override
  Future<OwnerUser> login(String username, String password) async {
    expect(username, 'owner');
    expect(password, 'secret');
    return const OwnerUser(
      id: 'owner-id',
      username: 'owner',
      fullName: 'Owner Apotek',
      role: 'OWNER',
    );
  }

  @override
  Future<void> logout() async {}

  @override
  Future<OwnerSession?> restoreSession() async => null;
}

class _FakeMonitoringGateway implements OwnerMonitoringGateway {
  static const _report = SalesReport(
    totalRevenue: 150000,
    transactionCount: 2,
    averageTransaction: 75000,
    paymentMethods: [],
    topProducts: [],
    trend: [],
  );

  @override
  Future<OwnerDashboardData> dashboard(DateTime now) async =>
      const OwnerDashboardData(
        report: _report,
        lowStockProducts: [],
        productCount: 12,
        latestSales: [],
      );

  @override
  Future<List<OwnerProduct>> products({String search = ''}) async => const [];

  @override
  Future<SalesReport> report(DateTime startDate, DateTime endDate) async =>
      _report;

  @override
  Future<PagedSales> sales({
    int page = 1,
    int limit = 10,
    String search = '',
  }) async =>
      const PagedSales(sales: [], total: 0, page: 1, limit: 10);

  @override
  Future<OwnerSale> saleDetail(String id) async => const OwnerSale(
        id: 'sale',
        invoiceNumber: 'INV',
        createdAt: null,
        totalAmount: 0,
        paidAmount: 0,
        changeAmount: 0,
        paymentMethod: 'CASH',
        status: 'COMPLETED',
        items: [],
      );
}
