import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../../categories/models/category.dart' as category_models;
import '../../products/models/product.dart';
import '../data/inventory_repository.dart';
import '../data/stock_repository.dart';
import '../models/inventory_item.dart';
import '../models/stock_movement.dart';

enum StockFilter { all, safe, low, out }

class InventoryController extends ChangeNotifier {
  InventoryController({
    required InventoryRepository repository,
    StockRepository? stockRepository,
    this.limit = 10,
  })  : _repository = repository,
        _stockRepository = stockRepository;

  final InventoryRepository _repository;
  final StockRepository? _stockRepository;
  final int limit;

  List<InventoryItem> _items = [];
  List<category_models.Category> _categories = [];
  int _total = 0;
  int _page = 1;
  int? _categoryId;
  String _search = '';
  StockFilter _stockFilter = StockFilter.all;
  bool _isLoading = false;
  bool _isLoadingCategories = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _categoriesError;
  String? _submitError;

  List<InventoryItem> get items => List.unmodifiable(_items);
  List<InventoryItem> get filteredItems => switch (_stockFilter) {
        StockFilter.all => List.unmodifiable(_items),
        StockFilter.safe =>
          _items.where((item) => item.stockStatus == StockStatus.safe).toList(),
        StockFilter.low =>
          _items.where((item) => item.stockStatus == StockStatus.low).toList(),
        StockFilter.out =>
          _items.where((item) => item.stockStatus == StockStatus.out).toList(),
      };
  List<category_models.Category> get categories =>
      List.unmodifiable(_categories);
  int get total => _total;
  int get page => _page;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);
  int get lowStockCount =>
      _items.where((item) => item.stockStatus == StockStatus.low).length;
  int get outOfStockCount =>
      _items.where((item) => item.stockStatus == StockStatus.out).length;
  int? get categoryId => _categoryId;
  String get search => _search;
  StockFilter get stockFilter => _stockFilter;
  bool get isLoading => _isLoading;
  bool get isLoadingCategories => _isLoadingCategories;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get categoriesError => _categoriesError;
  String? get submitError => _submitError;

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

  Future<void> loadCategories({bool retry = false}) async {
    if (_isLoadingCategories || (_categories.isNotEmpty && !retry)) return;
    _isLoadingCategories = true;
    _categoriesError = null;
    notifyListeners();
    try {
      _categories = await _repository.fetchCategories();
    } on ApiException catch (error) {
      _categoriesError = error.message;
    } finally {
      _isLoadingCategories = false;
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

  void setStockFilter(StockFilter value) {
    _stockFilter = value;
    notifyListeners();
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<List<Product>> searchActiveProducts(String query) {
    return _repository.fetchActiveProducts(search: query);
  }

  Future<StockMovement?> submitStockIn({
    required String productId,
    required int quantity,
    String? reason,
    String? reference,
  }) {
    return _runStockMutation(
      () => _requireStockRepository().stockIn(
        productId: productId,
        quantity: quantity,
        reason: reason,
        reference: reference,
      ),
    );
  }

  Future<StockMovement?> submitStockOut({
    required String productId,
    required int quantity,
    String? reason,
    String? reference,
  }) {
    return _runStockMutation(
      () => _requireStockRepository().stockOut(
        productId: productId,
        quantity: quantity,
        reason: reason,
        reference: reference,
      ),
    );
  }

  Future<StockAdjustmentResult?> submitAdjustment({
    required String productId,
    required int actualStock,
    String? reason,
    String? reference,
  }) {
    return _runStockMutation(
      () => _requireStockRepository().adjust(
        productId: productId,
        actualStock: actualStock,
        reason: reason,
        reference: reference,
      ),
    );
  }

  StockRepository _requireStockRepository() {
    final repo = _stockRepository;
    if (repo == null) {
      throw StateError('StockRepository is not configured.');
    }
    return repo;
  }

  Future<T?> _runStockMutation<T>(Future<T> Function() action) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();
    try {
      final result = await action();
      await fetch(page: _page);
      return result;
    } on ApiException catch (error) {
      _submitError = error.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
