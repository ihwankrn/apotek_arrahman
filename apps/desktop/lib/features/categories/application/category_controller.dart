import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/category_repository.dart';
import '../models/category.dart' as category_model;

enum CategoryStatusFilter { all, active, inactive }

class CategoryController extends ChangeNotifier {
  CategoryController({
    required CategoryRepository repository,
    this.limit = 10,
  }) : _repository = repository;

  final CategoryRepository _repository;
  final int limit;

  List<category_model.Category> _items = [];
  int _total = 0;
  int _page = 1;
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _search = '';
  CategoryStatusFilter _statusFilter = CategoryStatusFilter.all;

  List<category_model.Category> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get pageLimit => limit;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  CategoryStatusFilter get statusFilter => _statusFilter;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);

  List<category_model.Category> get filteredItems {
    switch (_statusFilter) {
      case CategoryStatusFilter.active:
        return _items.where((item) => item.isActive).toList(growable: false);
      case CategoryStatusFilter.inactive:
        return _items.where((item) => !item.isActive).toList(growable: false);
      case CategoryStatusFilter.all:
        return List.unmodifiable(_items);
    }
  }

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final targetPage = page ?? _page;
      final result = await _repository.fetch(
        page: targetPage,
        limit: limit,
        search: _search,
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

  Future<void> setSearch(String value) async {
    _search = value;
    await fetch(page: 1);
  }

  Future<void> setStatusFilter(CategoryStatusFilter value) async {
    _statusFilter = value;
    notifyListeners();
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<bool> create({
    required String name,
    String? description,
  }) async {
    return _mutate(() => _repository.create(
          name: name,
          description: description,
        ));
  }

  Future<bool> updateCategory({
    required category_model.Category category,
    required String name,
    String? description,
    required bool isActive,
  }) async {
    return _mutate(() => _repository.update(
          id: category.id,
          name: name,
          description: description,
          isActive: isActive,
        ));
  }

  Future<bool> deactivateCategory(category_model.Category category) async {
    return _mutate(() => _repository.deactivate(category.id));
  }

  Future<bool> _mutate(Future<Object?> Function() operation) async {
    _isMutating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await operation();
      await fetch(page: _page);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return false;
    } finally {
      _isMutating = false;
      notifyListeners();
    }
  }
}
