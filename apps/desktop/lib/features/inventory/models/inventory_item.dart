import '../../products/models/product.dart';

enum StockStatus { safe, low, out }

class InventoryItem {
  const InventoryItem(this.product);

  final Product product;

  StockStatus get stockStatus {
    if (product.stock == 0) return StockStatus.out;
    if (product.stock <= product.minimumStock) return StockStatus.low;
    return StockStatus.safe;
  }
}

class InventoryPage {
  const InventoryPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  final List<InventoryItem> items;
  final int total;
  final int page;
  final int limit;
}
