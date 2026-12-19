enum StockMovementType {
  stockIn,
  stockOut,
  stockAdjustment,
  openingBalance;

  String get apiValue => switch (this) {
        StockMovementType.stockIn => 'STOCK_IN',
        StockMovementType.stockOut => 'STOCK_OUT',
        StockMovementType.stockAdjustment => 'STOCK_ADJUSTMENT',
        StockMovementType.openingBalance => 'OPENING_BALANCE',
      };

  String get label => switch (this) {
        StockMovementType.stockIn => 'Stok Masuk',
        StockMovementType.stockOut => 'Stok Keluar',
        StockMovementType.stockAdjustment => 'Penyesuaian',
        StockMovementType.openingBalance => 'Saldo Awal',
      };

  static StockMovementType fromApi(Object? value) {
    if (value is! String) {
      throw const FormatException('Stock movement type is invalid.');
    }
    return switch (value) {
      'STOCK_IN' => StockMovementType.stockIn,
      'STOCK_OUT' => StockMovementType.stockOut,
      'STOCK_ADJUSTMENT' => StockMovementType.stockAdjustment,
      'OPENING_BALANCE' => StockMovementType.openingBalance,
      _ => throw FormatException('Unknown stock movement type: $value'),
    };
  }
}

class StockMovementProduct {
  const StockMovementProduct({
    required this.id,
    required this.name,
    required this.productCode,
    required this.stock,
    required this.baseUnitName,
    required this.baseUnitSymbol,
  });

  final String id;
  final String name;
  final String productCode;
  final int stock;
  final String baseUnitName;
  final String baseUnitSymbol;

  factory StockMovementProduct.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['name'] is! String ||
        value['productCode'] is! String ||
        value['stock'] is! int) {
      throw const FormatException('Stock movement product is invalid.');
    }
    final baseUnit = value['baseUnit'];
    var unitName = '';
    var unitSymbol = '';
    if (baseUnit is Map) {
      if (baseUnit['name'] is String) unitName = baseUnit['name'] as String;
      if (baseUnit['symbol'] is String) {
        unitSymbol = baseUnit['symbol'] as String;
      }
    }
    return StockMovementProduct(
      id: value['id'] as String,
      name: value['name'] as String,
      productCode: value['productCode'] as String,
      stock: value['stock'] as int,
      baseUnitName: unitName,
      baseUnitSymbol: unitSymbol,
    );
  }
}

class StockMovementUser {
  const StockMovementUser({
    required this.id,
    required this.username,
    required this.fullName,
  });

  final String id;
  final String username;
  final String fullName;

  factory StockMovementUser.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['username'] is! String ||
        value['fullName'] is! String) {
      throw const FormatException('Stock movement user is invalid.');
    }
    return StockMovementUser(
      id: value['id'] as String,
      username: value['username'] as String,
      fullName: value['fullName'] as String,
    );
  }
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.stockBefore,
    required this.stockAfter,
    required this.reason,
    required this.reference,
    required this.userId,
    required this.createdAt,
    required this.product,
    required this.user,
  });

  final String id;
  final String productId;
  final StockMovementType type;
  final int quantity;
  final int stockBefore;
  final int stockAfter;
  final String? reason;
  final String? reference;
  final String? userId;
  final DateTime createdAt;
  final StockMovementProduct product;
  final StockMovementUser? user;

  factory StockMovement.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['productId'] is! String ||
        value['quantity'] is! int ||
        value['stockBefore'] is! int ||
        value['stockAfter'] is! int ||
        value['createdAt'] is! String ||
        value['product'] == null) {
      throw const FormatException('Stock movement response has invalid shape.');
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    if (createdAt == null) {
      throw const FormatException('Stock movement createdAt is invalid.');
    }

    final reason = value['reason'];
    final reference = value['reference'];
    final userId = value['userId'];
    final userJson = value['user'];

    return StockMovement(
      id: value['id'] as String,
      productId: value['productId'] as String,
      type: StockMovementType.fromApi(value['type']),
      quantity: value['quantity'] as int,
      stockBefore: value['stockBefore'] as int,
      stockAfter: value['stockAfter'] as int,
      reason: reason is String && reason.trim().isNotEmpty ? reason : null,
      reference:
          reference is String && reference.trim().isNotEmpty ? reference : null,
      userId: userId is String ? userId : null,
      createdAt: createdAt.toLocal(),
      product: StockMovementProduct.fromJson(value['product']),
      user: userJson == null ? null : StockMovementUser.fromJson(userJson),
    );
  }
}

class StockMovementPage {
  const StockMovementPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<StockMovement> items;
  final int total;
  final int page;
  final int limit;

  factory StockMovementPage.fromJson(Object? value) {
    if (value is! Map ||
        value['data'] is! List ||
        value['total'] is! int ||
        value['page'] is! int ||
        value['limit'] is! int) {
      throw const FormatException(
        'Stock movement page response has invalid shape.',
      );
    }

    final rawList = value['data'] as List;
    return StockMovementPage(
      items: rawList.map(StockMovement.fromJson).toList(growable: false),
      total: value['total'] as int,
      page: value['page'] as int,
      limit: value['limit'] as int,
    );
  }
}

class StockAdjustmentResult {
  const StockAdjustmentResult({
    required this.difference,
    required this.movement,
  });

  final int difference;
  final StockMovement movement;

  factory StockAdjustmentResult.fromJson(Object? value) {
    if (value is! Map ||
        value['difference'] is! int ||
        value['movement'] == null) {
      throw const FormatException(
        'Stock adjustment response has invalid shape.',
      );
    }
    return StockAdjustmentResult(
      difference: value['difference'] as int,
      movement: StockMovement.fromJson(value['movement']),
    );
  }
}
