import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/product_repository.dart';
import '../models/product.dart' as product_model;

enum ProductStatusFilter { all, active, inactive }

class ProductController extends ChangeNotifier {
  ProductController({
    required ProductRepository repository,
    this.limit = 10,
  }) : _repository = repository;

  final ProductRepository _repository;
  final int limit;

  List<product_model.Product> _items = [];
  int _total = 0;
  int _page = 1;
  bool _isLoading = false;
  bool _isMutating = false;
  bool _isLoadingOptions = false;
  String? _errorMessage;
  String? _optionsError;
  String _search = '';
  int? _categoryId;
  ProductStatusFilter _statusFilter = ProductStatusFilter.all;
  product_model.ProductFormOptions? _options;

  List<product_model.Product> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  bool get isLoadingOptions => _isLoadingOptions;
  String? get errorMessage => _errorMessage;
  String? get optionsError => _optionsError;
  String get search => _search;
  int? get categoryId => _categoryId;
  ProductStatusFilter get statusFilter => _statusFilter;
  product_model.ProductFormOptions? get options => _options;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetch(
        page: page ?? _page,
        limit: limit,
        search: _search,
        categoryId: _categoryId,
        isActive: switch (_statusFilter) {
          ProductStatusFilter.all => null,
          ProductStatusFilter.active => true,
          ProductStatusFilter.inactive => false,
        },
      );
      _items = result.items;
      _total = result.total;
      _page = result.page;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadOptions({bool retry = false}) async {
    if (_isLoadingOptions || (_options != null && !retry)) return;
    _isLoadingOptions = true;
    _optionsError = null;
    notifyListeners();
    try {
      _options = await _repository.fetchFormOptions();
    } on ApiException catch (error) {
      _optionsError = error.message;
    } finally {
      _isLoadingOptions = false;
      notifyListeners();
    }
  }

  Future<void> setSearch(String value) async {
    _search = value;
    await fetch(page: 1);
  }

  Future<void> setCategory(int? value) async {
    _categoryId = value;
    await fetch(page: 1);
  }

  Future<void> setStatusFilter(ProductStatusFilter value) async {
    _statusFilter = value;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<bool> create({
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
  }) {
    return _mutate(
      () => _repository.create(
        categoryId: categoryId,
        baseUnitId: baseUnitId,
        supplierId: supplierId,
        name: name,
        productCode: productCode,
        brand: brand,
        description: description,
        purchasePrice: purchasePrice,
        sellingPrice: sellingPrice,
        minimumStock: minimumStock,
        stock: stock,
        medicineType: medicineType,
        requiresPrescription: requiresPrescription,
        barcodes: barcodes,
      ),
      page: 1,
    );
  }

  Future<bool> updateProduct({
    required product_model.Product product,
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
    required List<String> barcodes,
  }) {
    return _mutate(
      () => _repository.update(
        id: product.id,
        categoryId: categoryId,
        baseUnitId: baseUnitId,
        supplierId: supplierId,
        name: name,
        productCode: productCode,
        brand: brand,
        description: description,
        purchasePrice: purchasePrice,
        sellingPrice: sellingPrice,
        minimumStock: minimumStock,
        medicineType: medicineType,
        requiresPrescription: requiresPrescription,
        isActive: product.isActive,
        barcodes: barcodes,
      ),
    );
  }

  Future<bool> setActive(
    product_model.Product product, {
    required bool isActive,
  }) {
    return _mutate(
      () => _repository.setActive(id: product.id, isActive: isActive),
    );
  }

  Future<bool> deactivate(product_model.Product product) {
    return _mutate(() => _repository.deactivate(product.id));
  }

  Future<bool> _mutate(
    Future<Object?> Function() operation, {
    int? page,
  }) async {
    _isMutating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await operation();
      await fetch(page: page ?? _page);
      return _errorMessage == null;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }
}
