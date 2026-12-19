import 'package:flutter_test/flutter_test.dart';

import 'package:apotek_desktop/features/inventory/models/inventory_item.dart';
import 'package:apotek_desktop/features/products/models/product.dart';

void main() {
  test('derives safe, low, and out-of-stock states from backend values', () {
    expect(_item(stock: 0, minimumStock: 0).stockStatus, StockStatus.out);
    expect(_item(stock: 3, minimumStock: 5).stockStatus, StockStatus.low);
    expect(_item(stock: 5, minimumStock: 5).stockStatus, StockStatus.low);
    expect(_item(stock: 6, minimumStock: 5).stockStatus, StockStatus.safe);
  });
}

InventoryItem _item({required int stock, required int minimumStock}) {
  return InventoryItem(
    Product.fromJson({
      'id': 'product-$stock',
      'category': {
        'id': 1,
        'name': 'Obat Bebas',
        'description': null,
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
      'supplier': null,
      'name': 'Paracetamol',
      'productCode': 'PARA',
      'brand': null,
      'description': null,
      'purchasePrice': '1000',
      'sellingPrice': '1500',
      'minimumStock': minimumStock,
      'stock': stock,
      'baseUnit': {
        'id': 1,
        'name': 'Tablet',
        'symbol': 'tab',
        'isActive': true,
        'createdAt': null,
        'updatedAt': null,
      },
      'medicineType': null,
      'requiresPrescription': false,
      'isActive': true,
      'barcodes': [],
      'productUnits': [],
      'createdAt': null,
      'updatedAt': null,
    }),
  );
}
