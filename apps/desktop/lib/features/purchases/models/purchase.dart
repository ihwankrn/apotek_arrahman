enum PurchaseStatus {
  draft,
  received,
  cancelled;

  String get apiValue => switch (this) {
        PurchaseStatus.draft => 'DRAFT',
        PurchaseStatus.received => 'RECEIVED',
        PurchaseStatus.cancelled => 'CANCELLED',
      };

  String get label => switch (this) {
        PurchaseStatus.draft => 'Draft',
        PurchaseStatus.received => 'Diterima',
        PurchaseStatus.cancelled => 'Dibatalkan',
      };

  static PurchaseStatus fromApi(Object? value) {
    if (value is! String) {
      throw const FormatException('Purchase status is invalid.');
    }
    return switch (value) {
      'DRAFT' => PurchaseStatus.draft,
      'RECEIVED' => PurchaseStatus.received,
      'CANCELLED' => PurchaseStatus.cancelled,
      _ => throw FormatException('Unknown purchase status: $value'),
    };
  }
}

class PurchaseSupplier {
  const PurchaseSupplier({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    required this.isActive,
  });

  final int id;
  final String name;
  final String? phone;
  final String? email;
  final bool isActive;

  factory PurchaseSupplier.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! int ||
        value['name'] is! String ||
        value['isActive'] is! bool) {
      throw const FormatException('Purchase supplier is invalid.');
    }
    return PurchaseSupplier(
      id: value['id'] as int,
      name: value['name'] as String,
      phone: value['phone'] as String?,
      email: value['email'] as String?,
      isActive: value['isActive'] as bool,
    );
  }
}

class PurchaseUser {
  const PurchaseUser({
    required this.id,
    required this.username,
    required this.fullName,
  });

  final String id;
  final String username;
  final String fullName;

  factory PurchaseUser.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['username'] is! String ||
        value['fullName'] is! String) {
      throw const FormatException('Purchase user is invalid.');
    }
    return PurchaseUser(
      id: value['id'] as String,
      username: value['username'] as String,
      fullName: value['fullName'] as String,
    );
  }
}

class PurchaseItemProduct {
  const PurchaseItemProduct({
    required this.id,
    required this.name,
    required this.productCode,
    required this.stock,
    required this.isActive,
    this.baseUnitSymbol = '',
  });

  final String id;
  final String name;
  final String productCode;
  final int stock;
  final bool isActive;
  final String baseUnitSymbol;

  factory PurchaseItemProduct.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['name'] is! String ||
        value['productCode'] is! String ||
        value['stock'] is! int ||
        value['isActive'] is! bool) {
      throw const FormatException('Purchase item product is invalid.');
    }
    var symbol = '';
    final baseUnit = value['baseUnit'];
    if (baseUnit is Map && baseUnit['symbol'] is String) {
      symbol = baseUnit['symbol'] as String;
    }
    return PurchaseItemProduct(
      id: value['id'] as String,
      name: value['name'] as String,
      productCode: value['productCode'] as String,
      stock: value['stock'] as int,
      isActive: value['isActive'] as bool,
      baseUnitSymbol: symbol,
    );
  }
}

class PurchaseItem {
  const PurchaseItem({
    required this.id,
    required this.purchaseId,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.quantity,
    required this.purchasePrice,
    required this.subtotal,
    this.product,
  });

  final String id;
  final String purchaseId;
  final String productId;
  final String productName;
  final String productCode;
  final int quantity;
  final double purchasePrice;
  final double subtotal;
  final PurchaseItemProduct? product;

  factory PurchaseItem.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['purchaseId'] is! String ||
        value['productId'] is! String ||
        value['productName'] is! String ||
        value['productCode'] is! String ||
        value['quantity'] is! int) {
      throw const FormatException('Purchase item has invalid shape.');
    }

    final price = _parseDouble(value['purchasePrice']);
    final sub = _parseDouble(value['subtotal']);
    final prodJson = value['product'];

    return PurchaseItem(
      id: value['id'] as String,
      purchaseId: value['purchaseId'] as String,
      productId: value['productId'] as String,
      productName: value['productName'] as String,
      productCode: value['productCode'] as String,
      quantity: value['quantity'] as int,
      purchasePrice: price,
      subtotal: sub,
      product: prodJson != null ? PurchaseItemProduct.fromJson(prodJson) : null,
    );
  }
}

class Purchase {
  const Purchase({
    required this.id,
    required this.purchaseNumber,
    required this.supplierId,
    required this.status,
    required this.totalAmount,
    this.notes,
    required this.createdById,
    this.receivedById,
    this.receivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.supplier,
    this.createdBy,
    this.receivedBy,
    this.items = const [],
  });

  final String id;
  final String purchaseNumber;
  final int supplierId;
  final PurchaseStatus status;
  final double totalAmount;
  final String? notes;
  final String createdById;
  final String? receivedById;
  final DateTime? receivedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final PurchaseSupplier? supplier;
  final PurchaseUser? createdBy;
  final PurchaseUser? receivedBy;
  final List<PurchaseItem> items;

  factory Purchase.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! String ||
        value['purchaseNumber'] is! String ||
        value['supplierId'] is! int ||
        value['createdById'] is! String ||
        value['createdAt'] is! String ||
        value['updatedAt'] is! String) {
      throw const FormatException('Purchase has invalid shape.');
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    final updatedAt = DateTime.tryParse(value['updatedAt'] as String);
    if (createdAt == null || updatedAt == null) {
      throw const FormatException('Purchase date is invalid.');
    }

    DateTime? receivedAt;
    if (value['receivedAt'] is String) {
      receivedAt = DateTime.tryParse(value['receivedAt'] as String)?.toLocal();
    }

    final total = _parseDouble(value['totalAmount']);
    final supplierJson = value['supplier'];
    final createdByJson = value['createdBy'];
    final receivedByJson = value['receivedBy'];
    final rawItems = value['items'];

    return Purchase(
      id: value['id'] as String,
      purchaseNumber: value['purchaseNumber'] as String,
      supplierId: value['supplierId'] as int,
      status: PurchaseStatus.fromApi(value['status']),
      totalAmount: total,
      notes: value['notes'] as String?,
      createdById: value['createdById'] as String,
      receivedById: value['receivedById'] as String?,
      receivedAt: receivedAt,
      createdAt: createdAt.toLocal(),
      updatedAt: updatedAt.toLocal(),
      supplier: supplierJson != null ? PurchaseSupplier.fromJson(supplierJson) : null,
      createdBy: createdByJson != null ? PurchaseUser.fromJson(createdByJson) : null,
      receivedBy: receivedByJson != null ? PurchaseUser.fromJson(receivedByJson) : null,
      items: rawItems is List
          ? rawItems.map(PurchaseItem.fromJson).toList(growable: false)
          : const [],
    );
  }
}

class PurchasePage {
  const PurchasePage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<Purchase> items;
  final int total;
  final int page;
  final int limit;

  factory PurchasePage.fromJson(Object? value) {
    if (value is! Map ||
        value['data'] is! List ||
        value['total'] is! int ||
        value['page'] is! int ||
        value['limit'] is! int) {
      throw const FormatException('Purchase page response has invalid shape.');
    }

    final rawList = value['data'] as List;
    return PurchasePage(
      items: rawList.map(Purchase.fromJson).toList(growable: false),
      total: value['total'] as int,
      page: value['page'] as int,
      limit: value['limit'] as int,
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
