class ProductBatchItem {
  const ProductBatchItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.unitSymbol,
    required this.batchNumber,
    required this.expiryDate,
    required this.initialQuantity,
    required this.remainingQuantity,
    required this.isActive,
    required this.daysUntilExpiry,
    required this.expiryStatus,
    this.purchasePrice,
    this.notes,
  });

  final String id;
  final String productId;
  final String productName;
  final String productCode;
  final String unitSymbol;
  final String batchNumber;
  final DateTime expiryDate;
  final int initialQuantity;
  final int remainingQuantity;
  final double? purchasePrice;
  final String? notes;
  final bool isActive;
  final int daysUntilExpiry;
  final String expiryStatus;

  String get statusLabel => switch (expiryStatus) {
        'EXPIRED' => 'Kedaluwarsa',
        'EXPIRING_SOON' => 'Segera Kedaluwarsa',
        _ => 'Aman',
      };

  factory ProductBatchItem.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('ProductBatch JSON must be an object');
    }
    final product = json['product'] as Map<String, dynamic>?;
    final baseUnit = product?['baseUnit'] as Map<String, dynamic>?;
    final rawPrice = json['purchasePrice'];
    return ProductBatchItem(
      id: json['id']?.toString() ?? '',
      productId: json['productId']?.toString() ?? '',
      productName: product?['name']?.toString() ?? '-',
      productCode: product?['productCode']?.toString() ?? '-',
      unitSymbol: baseUnit?['symbol']?.toString() ?? 'pcs',
      batchNumber: json['batchNumber']?.toString() ?? '-',
      expiryDate: DateTime.tryParse(json['expiryDate']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      initialQuantity: (json['initialQuantity'] as num?)?.toInt() ?? 0,
      remainingQuantity: (json['remainingQuantity'] as num?)?.toInt() ?? 0,
      purchasePrice: rawPrice is num
          ? rawPrice.toDouble()
          : double.tryParse(rawPrice?.toString() ?? ''),
      notes: json['notes']?.toString(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt() ?? 0,
      expiryStatus: json['expiryStatus']?.toString() ?? 'SAFE',
    );
  }
}

class PaginatedBatches {
  const PaginatedBatches({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  final List<ProductBatchItem> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  factory PaginatedBatches.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('PaginatedBatches JSON must be an object');
    }
    final rawData = json['data'];
    final rawMeta = json['meta'];
    if (rawData is! List || rawMeta is! Map<String, dynamic>) {
      throw const FormatException('PaginatedBatches data/meta invalid');
    }
    return PaginatedBatches(
      items: rawData.map(ProductBatchItem.fromJson).toList(growable: false),
      total: (rawMeta['total'] as num?)?.toInt() ?? 0,
      page: (rawMeta['page'] as num?)?.toInt() ?? 1,
      limit: (rawMeta['limit'] as num?)?.toInt() ?? 20,
      totalPages: (rawMeta['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}

class BatchAlertsSummary {
  const BatchAlertsSummary({
    required this.daysAhead,
    required this.totalActiveBatches,
    required this.expiredCount,
    required this.expiringSoonCount,
  });

  final int daysAhead;
  final int totalActiveBatches;
  final int expiredCount;
  final int expiringSoonCount;

  factory BatchAlertsSummary.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('BatchAlertsSummary JSON must be an object');
    }
    return BatchAlertsSummary(
      daysAhead: (json['daysAhead'] as num?)?.toInt() ?? 30,
      totalActiveBatches: (json['totalActiveBatches'] as num?)?.toInt() ?? 0,
      expiredCount: (json['expiredCount'] as num?)?.toInt() ?? 0,
      expiringSoonCount: (json['expiringSoonCount'] as num?)?.toInt() ?? 0,
    );
  }
}
