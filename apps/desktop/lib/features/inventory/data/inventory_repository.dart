import '../../../core/networking/api_exception.dart';
import '../../categories/data/category_repository.dart';
import '../../categories/models/category.dart';
import '../../products/data/product_repository.dart';
import '../../products/models/product.dart';
import '../models/inventory_item.dart';

class InventoryRepository {
  const InventoryRepository({
    required ProductRepository productRepository,
    required CategoryRepository categoryRepository,
  })  : _productRepository = productRepository,
        _categoryRepository = categoryRepository;

  final ProductRepository _productRepository;
  final CategoryRepository _categoryRepository;

  Future<InventoryPage> fetch({
    required int page,
    required int limit,
    String? search,
    int? categoryId,
  }) async {
    final result = await _productRepository.fetch(
      page: page,
      limit: limit,
      search: search,
      categoryId: categoryId,
    );
    return InventoryPage(
      items: result.items.map(InventoryItem.new).toList(growable: false),
      total: result.total,
      page: result.page,
      limit: result.limit,
    );
  }

  Future<List<Category>> fetchCategories() async {
    const limit = 100;
    final categories = <Category>[];
    var page = 1;
    var total = 0;
    do {
      final result = await _categoryRepository.fetch(
        page: page,
        limit: limit,
      );
      categories.addAll(result.items);
      total = result.total;
      if (categories.length < total && result.items.isEmpty) {
        throw const ApiException(
          kind: ApiExceptionKind.invalidResponse,
          message: 'Daftar kategori tidak lengkap dari server.',
        );
      }
      page++;
    } while (categories.length < total);
    return List.unmodifiable(categories);
  }

  Future<List<Product>> fetchActiveProducts({
    String? search,
    int limit = 50,
  }) async {
    final result = await _productRepository.fetch(
      page: 1,
      limit: limit,
      search: search,
      isActive: true,
    );
    return List.unmodifiable(result.items);
  }
}
