import '../../../core/networking/api_client.dart';
import '../../../core/networking/api_exception.dart';
import '../../categories/models/category.dart';
import '../../suppliers/models/supplier.dart';
import '../../units/models/unit.dart';
import '../models/product.dart';

class ProductRepository {
  const ProductRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<ProductPage> fetch({
    required int page,
    required int limit,
    String? search,
    int? categoryId,
    bool? isActive,
  }) async {
    final response = await _apiClient.get(
      '/products',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'categoryId': '$categoryId',
        if (isActive != null) 'isActive': '$isActive',
      },
    );
    try {
      return ProductPage.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: 'Data produk dari server tidak valid.',
        cause: error,
      );
    }
  }

  Future<Product> fetchById(String id) async {
    final response = await _apiClient.get('/products/$id');
    return _parseProduct(response, 'Detail produk dari server tidak valid.');
  }

  Future<ProductFormOptions> fetchFormOptions() async {
    final categoriesFuture = _fetchAllPages<Category>(
      path: '/categories',
      parse: (value) {
        final page = CategoryPage.fromJson(value);
        return (items: page.items, total: page.total);
      },
    );
    final unitsFuture = _fetchAllPages<Unit>(
      path: '/units',
      parse: (value) {
        final page = UnitPage.fromJson(value);
        return (items: page.items, total: page.total);
      },
    );
    final suppliersFuture = _fetchAllPages<Supplier>(
      path: '/suppliers',
      parse: (value) {
        final page = SupplierPage.fromJson(value);
        return (items: page.items, total: page.total);
      },
    );
    final options = await Future.wait<Object>([
      categoriesFuture,
      unitsFuture,
      suppliersFuture,
    ]);
    return ProductFormOptions(
      categories: options[0] as List<Category>,
      units: options[1] as List<Unit>,
      suppliers: options[2] as List<Supplier>,
    );
  }

  Future<Product> create({
    required int categoryId,
    required int baseUnitId,
    int? supplierId,
    required String name,
    required String productCode,
    String? brand,
    String? description,
    required double purchasePrice,
    required double sellingPrice,
    required int minimumStock,
    required int stock,
    String? medicineType,
    required bool requiresPrescription,
    required List<String> barcodes,
  }) async {
    final response = await _apiClient.post(
      '/products',
      body: {
        'categoryId': categoryId,
        if (supplierId != null) 'supplierId': supplierId,
        'name': name,
        'productCode': productCode,
        if (brand != null) 'brand': brand,
        if (description != null) 'description': description,
        'purchasePrice': purchasePrice,
        'sellingPrice': sellingPrice,
        'minimumStock': minimumStock,
        'stock': stock,
        'baseUnitId': baseUnitId,
        if (medicineType != null) 'medicineType': medicineType,
        'requiresPrescription': requiresPrescription,
        if (barcodes.isNotEmpty)
          'barcodes': barcodes.map((barcode) => {'barcode': barcode}).toList(),
      },
    );
    return _parseProduct(response, 'Respons produk baru tidak valid.');
  }

  Future<Product> update({
    required String id,
    required int categoryId,
    required int baseUnitId,
    required int? supplierId,
    required String name,
    required String productCode,
    String? brand,
    String? description,
    required double purchasePrice,
    required double sellingPrice,
    required int minimumStock,
    String? medicineType,
    required bool requiresPrescription,
    required bool isActive,
    required List<String> barcodes,
  }) async {
    final response = await _apiClient.patch(
      '/products/$id',
      body: {
        'categoryId': categoryId,
        'supplierId': supplierId,
        'name': name,
        'productCode': productCode,
        'brand': brand,
        'description': description,
        'purchasePrice': purchasePrice,
        'sellingPrice': sellingPrice,
        'minimumStock': minimumStock,
        'baseUnitId': baseUnitId,
        'medicineType': medicineType,
        'requiresPrescription': requiresPrescription,
        'isActive': isActive,
        'barcodes': barcodes.map((barcode) => {'barcode': barcode}).toList(),
      },
    );
    return _parseProduct(response, 'Respons pembaruan produk tidak valid.');
  }

  Future<Product> setActive({
    required String id,
    required bool isActive,
  }) async {
    final response = await _apiClient.patch(
      '/products/$id',
      body: {'isActive': isActive},
    );
    return _parseProduct(
        response, 'Respons perubahan status produk tidak valid.');
  }

  Future<Product> deactivate(String id) async {
    final response = await _apiClient.delete('/products/$id');
    return _parseProduct(response, 'Respons penonaktifan produk tidak valid.');
  }

  Future<List<T>> _fetchAllPages<T>({
    required String path,
    required ({List<T> items, int total}) Function(Object?) parse,
  }) async {
    const limit = 100;
    final items = <T>[];
    var total = 0;
    var pageNumber = 1;
    do {
      final response = await _apiClient.get(
        path,
        queryParameters: {'page': '$pageNumber', 'limit': '$limit'},
      );
      late ({List<T> items, int total}) page;
      try {
        page = parse(response);
      } on FormatException catch (error) {
        throw ApiException(
          kind: ApiExceptionKind.invalidResponse,
          message: 'Data pilihan form produk dari server tidak valid.',
          cause: error,
        );
      }
      items.addAll(page.items);
      total = page.total;
      if (items.length < total && page.items.isEmpty) {
        throw const ApiException(
          kind: ApiExceptionKind.invalidResponse,
          message: 'Daftar pilihan form produk tidak lengkap dari server.',
        );
      }
      pageNumber++;
    } while (items.length < total);
    return items;
  }

  Product _parseProduct(Object? response, String message) {
    try {
      return Product.fromJson(response);
    } on FormatException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.invalidResponse,
        message: message,
        cause: error,
      );
    }
  }
}
