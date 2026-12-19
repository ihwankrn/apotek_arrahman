class OwnerProduct {
  const OwnerProduct({
    required this.id,
    required this.name,
    required this.productCode,
    required this.stock,
    required this.minimumStock,
    this.unit,
  });

  final String id;
  final String name;
  final String productCode;
  final double stock;
  final double minimumStock;
  final String? unit;

  bool get isLowStock => stock <= minimumStock;

  factory OwnerProduct.fromJson(Map<String, dynamic> json) {
    final unitJson = json['baseUnit'];
    return OwnerProduct(
      id: _string(json['id']),
      name: _string(json['name']),
      productCode: _string(json['productCode']),
      stock: _number(json['stock']),
      minimumStock: _number(json['minimumStock']),
      unit:
          unitJson is Map<String, dynamic> ? _string(unitJson['symbol']) : null,
    );
  }
}

class SaleItem {
  const SaleItem({
    required this.productName,
    required this.quantity,
    required this.sellingPrice,
    required this.subtotal,
  });

  final String productName;
  final int quantity;
  final double sellingPrice;
  final double subtotal;

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
        productName: _string(json['productName']),
        quantity: _integer(json['quantity']),
        sellingPrice: _number(json['sellingPrice']),
        subtotal: _number(json['subtotal']),
      );
}

class OwnerSale {
  const OwnerSale({
    required this.id,
    required this.invoiceNumber,
    required this.createdAt,
    required this.totalAmount,
    required this.paidAmount,
    required this.changeAmount,
    required this.paymentMethod,
    required this.status,
    required this.items,
    this.customerName,
    this.cashier,
  });

  final String id;
  final String invoiceNumber;
  final DateTime? createdAt;
  final double totalAmount;
  final double paidAmount;
  final double changeAmount;
  final String paymentMethod;
  final String status;
  final List<SaleItem> items;
  final String? customerName;
  final String? cashier;

  factory OwnerSale.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    final rawItems = json['items'];
    return OwnerSale(
      id: _string(json['id']),
      invoiceNumber: _string(json['invoiceNumber']),
      createdAt: DateTime.tryParse(_string(json['createdAt']))?.toLocal(),
      totalAmount: _number(json['totalAmount']),
      paidAmount: _number(json['paidAmount']),
      changeAmount: _number(json['changeAmount']),
      paymentMethod: _string(json['paymentMethod']),
      status: _string(json['status']),
      items: rawItems is List
          ? _mapList(rawItems, 'item transaksi').map(SaleItem.fromJson).toList()
          : throw const FormatException('Daftar item transaksi tidak valid.'),
      customerName: _nullableString(json['customerName']),
      cashier: userJson is Map<String, dynamic>
          ? _nullableString(userJson['fullName']) ??
              _nullableString(userJson['username'])
          : null,
    );
  }
}

class SalesReport {
  const SalesReport({
    required this.totalRevenue,
    required this.transactionCount,
    required this.averageTransaction,
    required this.paymentMethods,
    required this.topProducts,
    required this.trend,
  });

  final double totalRevenue;
  final int transactionCount;
  final double averageTransaction;
  final List<PaymentSummary> paymentMethods;
  final List<TopProductSummary> topProducts;
  final List<TrendPoint> trend;

  factory SalesReport.fromJson(Map<String, dynamic> json) => SalesReport(
        totalRevenue: _number(json['totalRevenue']),
        transactionCount: _integer(json['transactionCount']),
        averageTransaction: _number(json['averageTransaction']),
        paymentMethods: _list(json['paymentMethodBreakdown'])
            .map(PaymentSummary.fromJson)
            .toList(),
        topProducts:
            _list(json['topProducts']).map(TopProductSummary.fromJson).toList(),
        trend: _list(json['trend']).map(TrendPoint.fromJson).toList(),
      );
}

class PaymentSummary {
  const PaymentSummary({
    required this.method,
    required this.count,
    required this.totalAmount,
  });

  final String method;
  final int count;
  final double totalAmount;

  factory PaymentSummary.fromJson(Map<String, dynamic> json) => PaymentSummary(
        method: _string(json['paymentMethod']),
        count: _integer(json['count']),
        totalAmount: _number(json['totalAmount']),
      );
}

class TopProductSummary {
  const TopProductSummary({
    required this.name,
    required this.code,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final String code;
  final int quantity;
  final double revenue;

  factory TopProductSummary.fromJson(Map<String, dynamic> json) =>
      TopProductSummary(
        name: _string(json['productName']),
        code: _string(json['productCode']),
        quantity: _integer(json['totalQuantity']),
        revenue: _number(json['totalRevenue']),
      );
}

class TrendPoint {
  const TrendPoint({
    required this.period,
    required this.count,
    required this.totalAmount,
  });

  final String period;
  final int count;
  final double totalAmount;

  factory TrendPoint.fromJson(Map<String, dynamic> json) => TrendPoint(
        period: _string(json['period']),
        count: _integer(json['count']),
        totalAmount: _number(json['totalAmount']),
      );
}

class PagedSales {
  const PagedSales({
    required this.sales,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<OwnerSale> sales;
  final int total;
  final int page;
  final int limit;

  bool get hasNextPage => page * limit < total;
}

List<Map<String, dynamic>> _list(Object? value) {
  if (value is! List) {
    throw const FormatException('Daftar laporan tidak valid.');
  }
  return _mapList(value, 'laporan');
}

List<Map<String, dynamic>> _mapList(List<Object?> values, String field) {
  if (values.any((value) => value is! Map<String, dynamic>)) {
    throw FormatException('Daftar $field tidak valid.');
  }
  return values.cast<Map<String, dynamic>>();
}

String _string(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  throw const FormatException('Field teks wajib pada respons API tidak valid.');
}

String? _nullableString(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

double _number(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null && parsed.isFinite) return parsed;
  }
  throw const FormatException(
      'Field angka wajib pada respons API tidak valid.');
}

int _integer(Object? value) {
  if (value is num && value == value.roundToDouble()) return value.toInt();
  throw const FormatException(
    'Field bilangan bulat wajib pada respons API tidak valid.',
  );
}
