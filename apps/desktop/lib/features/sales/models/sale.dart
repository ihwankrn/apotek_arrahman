enum PaymentMethod {
  cash,
  qris,
  transfer,
  debit;

  String get apiValue => switch (this) {
        PaymentMethod.cash => 'CASH',
        PaymentMethod.qris => 'QRIS',
        PaymentMethod.transfer => 'TRANSFER',
        PaymentMethod.debit => 'DEBIT',
      };

  String get label => switch (this) {
        PaymentMethod.cash => 'Tunai',
        PaymentMethod.qris => 'QRIS',
        PaymentMethod.transfer => 'Transfer',
        PaymentMethod.debit => 'Debit',
      };

  static PaymentMethod fromApi(Object? value) {
    if (value is! String) {
      throw const FormatException('Payment method is invalid.');
    }
    return switch (value) {
      'CASH' => PaymentMethod.cash,
      'QRIS' => PaymentMethod.qris,
      'TRANSFER' => PaymentMethod.transfer,
      'DEBIT' => PaymentMethod.debit,
      _ => throw FormatException('Unknown payment method: $value'),
    };
  }
}

enum SaleStatus {
  completed,
  cancelled;

  static SaleStatus fromApi(Object? value) {
    if (value is! String) {
      throw const FormatException('Sale status is invalid.');
    }
    return switch (value) {
      'COMPLETED' => SaleStatus.completed,
      'CANCELLED' => SaleStatus.cancelled,
      _ => throw FormatException('Unknown sale status: $value'),
    };
  }
}

class SaleUser {
  const SaleUser({
    required this.id,
    required this.username,
    required this.fullName,
  });

  final String id;
  final String username;
  final String fullName;

  factory SaleUser.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['username'] is! String ||
        value['fullName'] is! String) {
      throw const FormatException('Sale user is invalid.');
    }
    return SaleUser(
      id: value['id'] as String,
      username: value['username'] as String,
      fullName: value['fullName'] as String,
    );
  }
}

class SaleItem {
  const SaleItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.quantity,
    required this.sellingPrice,
    required this.subtotal,
  });

  final String id;
  final String saleId;
  final String productId;
  final String productName;
  final String productCode;
  final int quantity;
  final double sellingPrice;
  final double subtotal;

  factory SaleItem.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['saleId'] is! String ||
        value['productId'] is! String ||
        value['productName'] is! String ||
        value['productCode'] is! String ||
        value['quantity'] is! int) {
      throw const FormatException('Sale item has invalid shape.');
    }
    return SaleItem(
      id: value['id'] as String,
      saleId: value['saleId'] as String,
      productId: value['productId'] as String,
      productName: value['productName'] as String,
      productCode: value['productCode'] as String,
      quantity: value['quantity'] as int,
      sellingPrice: _parseDouble(value['sellingPrice']),
      subtotal: _parseDouble(value['subtotal']),
    );
  }
}

class Sale {
  const Sale({
    required this.id,
    required this.invoiceNumber,
    required this.totalAmount,
    required this.paidAmount,
    required this.changeAmount,
    required this.paymentMethod,
    required this.status,
    this.customerName,
    this.notes,
    required this.userId,
    this.user,
    this.items = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String invoiceNumber;
  final double totalAmount;
  final double paidAmount;
  final double changeAmount;
  final PaymentMethod paymentMethod;
  final SaleStatus status;
  final String? customerName;
  final String? notes;
  final String userId;
  final SaleUser? user;
  final List<SaleItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Sale.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['invoiceNumber'] is! String ||
        value['userId'] is! String ||
        value['createdAt'] is! String ||
        value['updatedAt'] is! String) {
      throw const FormatException('Sale has invalid shape.');
    }
    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    final updatedAt = DateTime.tryParse(value['updatedAt'] as String);
    if (createdAt == null || updatedAt == null) {
      throw const FormatException('Sale date is invalid.');
    }

    final userJson = value['user'];
    final rawItems = value['items'];

    return Sale(
      id: value['id'] as String,
      invoiceNumber: value['invoiceNumber'] as String,
      totalAmount: _parseDouble(value['totalAmount']),
      paidAmount: _parseDouble(value['paidAmount']),
      changeAmount: _parseDouble(value['changeAmount']),
      paymentMethod: PaymentMethod.fromApi(value['paymentMethod']),
      status: SaleStatus.fromApi(value['status']),
      customerName: value['customerName'] as String?,
      notes: value['notes'] as String?,
      userId: value['userId'] as String,
      user: userJson != null ? SaleUser.fromJson(userJson) : null,
      items: rawItems is List
          ? rawItems.map(SaleItem.fromJson).toList(growable: false)
          : const [],
      createdAt: createdAt.toLocal(),
      updatedAt: updatedAt.toLocal(),
    );
  }
}

double _parseDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw const FormatException('Invalid number format.');
}

class SalePage {
  const SalePage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<Sale> items;
  final int total;
  final int page;
  final int limit;

  factory SalePage.fromJson(Object? value) {
    if (value is! Map ||
        value['data'] is! List ||
        value['total'] is! int ||
        value['page'] is! int ||
        value['limit'] is! int) {
      throw const FormatException('Sale page response has invalid shape.');
    }
    return SalePage(
      items: (value['data'] as List)
          .map(Sale.fromJson)
          .toList(growable: false),
      total: value['total'] as int,
      page: value['page'] as int,
      limit: value['limit'] as int,
    );
  }
}

class PaymentMethodBreakdown {
  const PaymentMethodBreakdown({
    required this.paymentMethod,
    required this.count,
    required this.totalAmount,
  });

  final PaymentMethod paymentMethod;
  final int count;
  final double totalAmount;

  factory PaymentMethodBreakdown.fromJson(Object? value) {
    if (value is! Map || value['count'] is! int) {
      throw const FormatException('PaymentMethodBreakdown has invalid shape.');
    }
    return PaymentMethodBreakdown(
      paymentMethod: PaymentMethod.fromApi(value['paymentMethod']),
      count: value['count'] as int,
      totalAmount: _parseDouble(value['totalAmount']),
    );
  }
}

class TopSellingProduct {
  const TopSellingProduct({
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.totalQuantity,
    required this.totalRevenue,
  });

  final String productId;
  final String productName;
  final String productCode;
  final int totalQuantity;
  final double totalRevenue;

  factory TopSellingProduct.fromJson(Object? value) {
    if (value is! Map ||
        value['productId'] is! String ||
        value['productName'] is! String ||
        value['productCode'] is! String ||
        value['totalQuantity'] is! int) {
      throw const FormatException('TopSellingProduct has invalid shape.');
    }
    return TopSellingProduct(
      productId: value['productId'] as String,
      productName: value['productName'] as String,
      productCode: value['productCode'] as String,
      totalQuantity: value['totalQuantity'] as int,
      totalRevenue: _parseDouble(value['totalRevenue']),
    );
  }
}

class SalesTrendPoint {
  const SalesTrendPoint({
    required this.period,
    required this.count,
    required this.totalAmount,
  });

  final String period;
  final int count;
  final double totalAmount;

  factory SalesTrendPoint.fromJson(Object? value) {
    if (value is! Map ||
        value['period'] is! String ||
        value['count'] is! int) {
      throw const FormatException('SalesTrendPoint has invalid shape.');
    }
    return SalesTrendPoint(
      period: value['period'] as String,
      count: value['count'] as int,
      totalAmount: _parseDouble(value['totalAmount']),
    );
  }
}

class SalesReportSummary {
  const SalesReportSummary({
    required this.totalRevenue,
    required this.transactionCount,
    required this.averageTransaction,
    required this.paymentMethodBreakdown,
    required this.topProducts,
    required this.trend,
  });

  final double totalRevenue;
  final int transactionCount;
  final double averageTransaction;
  final List<PaymentMethodBreakdown> paymentMethodBreakdown;
  final List<TopSellingProduct> topProducts;
  final List<SalesTrendPoint> trend;

  factory SalesReportSummary.fromJson(Object? value) {
    if (value is! Map ||
        value['transactionCount'] is! int ||
        value['paymentMethodBreakdown'] is! List ||
        value['topProducts'] is! List ||
        value['trend'] is! List) {
      throw const FormatException('SalesReportSummary has invalid shape.');
    }
    return SalesReportSummary(
      totalRevenue: _parseDouble(value['totalRevenue']),
      transactionCount: value['transactionCount'] as int,
      averageTransaction: _parseDouble(value['averageTransaction']),
      paymentMethodBreakdown: (value['paymentMethodBreakdown'] as List)
          .map(PaymentMethodBreakdown.fromJson)
          .toList(growable: false),
      topProducts: (value['topProducts'] as List)
          .map(TopSellingProduct.fromJson)
          .toList(growable: false),
      trend: (value['trend'] as List)
          .map(SalesTrendPoint.fromJson)
          .toList(growable: false),
    );
  }
}
