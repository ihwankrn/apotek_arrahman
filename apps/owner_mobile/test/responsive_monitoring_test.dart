import 'package:apotek_owner_mobile/features/monitoring/data/monitoring_repository.dart';
import 'package:apotek_owner_mobile/features/monitoring/models/monitoring_models.dart';
import 'package:apotek_owner_mobile/features/monitoring/presentation/dashboard_screen.dart';
import 'package:apotek_owner_mobile/features/monitoring/presentation/reports_screen.dart';
import 'package:apotek_owner_mobile/features/monitoring/presentation/sales_history_screen.dart';
import 'package:apotek_owner_mobile/features/monitoring/presentation/stock_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('dashboard fits long low-stock names and invoices on phone',
      (tester) async {
    await _pumpPhone(
        tester, DashboardScreen(repository: _ResponsiveRepository()));
    await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();

    expect(find.text(_longProductName), findsOneWidget);
    expect(find.text(_longInvoice), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('owner-product-name')))
          .maxLines,
      2,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('owner-sale-invoice')))
          .overflow,
      TextOverflow.ellipsis,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('stock list keeps product details readable on phone',
      (tester) async {
    await _pumpPhone(tester, StockScreen(repository: _ResponsiveRepository()));

    final name = tester.widget<Text>(
      find.byKey(const ValueKey('owner-product-name')),
    );
    final code = tester.widget<Text>(
      find.byKey(const ValueKey('owner-product-code')),
    );
    expect(name.maxLines, 2);
    expect(name.overflow, TextOverflow.ellipsis);
    expect(code.maxLines, 1);
    expect(code.overflow, TextOverflow.ellipsis);
    expect(find.textContaining('Batas minimum:'), findsOneWidget);
    expect(find.textContaining('Stok: 2 tablet'), findsOneWidget);
    expect(find.text('Stok Menipis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sales history truncates long invoice without overflowing',
      (tester) async {
    await _pumpPhone(
      tester,
      SalesHistoryScreen(repository: _ResponsiveRepository()),
    );

    final invoice = tester.widget<Text>(
      find.byKey(const ValueKey('owner-sale-invoice')),
    );
    expect(invoice.maxLines, 1);
    expect(invoice.overflow, TextOverflow.ellipsis);
    expect(find.textContaining('Rp '), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports fit long product names and amounts on phone',
      (tester) async {
    await _pumpPhone(
        tester, ReportsScreen(repository: _ResponsiveRepository()));
    await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();

    final productName = tester.widget<Text>(find.text(_longProductName));
    expect(productName.maxLines, 2);
    expect(productName.overflow, TextOverflow.ellipsis);
    expect(find.textContaining('Produk terlaris'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpPhone(WidgetTester tester, Widget screen) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2400);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Owner Mobile')),
        body: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
  final layoutError = tester.takeException();
  expect(layoutError, isNull, reason: '$layoutError');
}

const _longProductName =
    'Paracetamol 500 mg tablet salut berlapis produksi apotek';
const _longInvoice = 'INV-20261213-VERY-LONG-INVOICE-IDENTIFIER-ABCD123456789';

class _ResponsiveRepository implements OwnerMonitoringGateway {
  static const _product = OwnerProduct(
    id: 'product-1',
    name: _longProductName,
    productCode: 'PRODUCT-CODE-WITH-A-VERY-LONG-UNBROKEN-VALUE-1234567890',
    stock: 2,
    minimumStock: 5,
    unit: 'tablet',
  );

  static const _sale = OwnerSale(
    id: 'sale-1',
    invoiceNumber: _longInvoice,
    createdAt: null,
    totalAmount: 125000,
    paidAmount: 130000,
    changeAmount: 5000,
    paymentMethod: 'CASH',
    status: 'COMPLETED',
    items: [
      SaleItem(
        productName: _longProductName,
        quantity: 2,
        sellingPrice: 62500,
        subtotal: 125000,
      ),
    ],
  );

  static const _report = SalesReport(
    totalRevenue: 125000,
    transactionCount: 1,
    averageTransaction: 125000,
    paymentMethods: [
      PaymentSummary(method: 'CASH', count: 1, totalAmount: 125000),
    ],
    topProducts: [
      TopProductSummary(
        name: _longProductName,
        code: 'PRODUCT-CODE-WITH-A-VERY-LONG-UNBROKEN-VALUE-1234567890',
        quantity: 2,
        revenue: 125000,
      ),
    ],
    trend: [
      TrendPoint(period: '2026-12-13', count: 1, totalAmount: 125000),
    ],
  );

  @override
  Future<OwnerDashboardData> dashboard(DateTime now) async =>
      const OwnerDashboardData(
        report: _report,
        lowStockProducts: [_product],
        productCount: 1,
        latestSales: [_sale],
      );

  @override
  Future<List<OwnerProduct>> products({String search = ''}) async =>
      const [_product];

  @override
  Future<SalesReport> report(DateTime startDate, DateTime endDate) async =>
      _report;

  @override
  Future<PagedSales> sales({
    int page = 1,
    int limit = 10,
    String search = '',
  }) async =>
      const PagedSales(sales: [_sale], total: 1, page: 1, limit: 10);

  @override
  Future<OwnerSale> saleDetail(String id) async => _sale;
}
