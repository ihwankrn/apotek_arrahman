import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/stock_repository.dart';
import '../models/stock_movement.dart';

class StockMovementController extends ChangeNotifier {
  StockMovementController({
    required StockRepository repository,
    this.productId,
    this.limit = 10,
  }) : _repository = repository;

  final StockRepository _repository;
  final String? productId;
  final int limit;

  List<StockMovement> _items = [];
  int _total = 0;
  int _page = 1;
  StockMovementType? _typeFilter;
  String _search = '';
  bool _isLoading = false;
  String? _errorMessage;

  List<StockMovement> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);
  StockMovementType? get typeFilter => _typeFilter;
  String get search => _search;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final targetPage = page ?? _page;
      final scopedProductId = productId;
      final result = scopedProductId != null
          ? await _repository.fetchProductMovements(
              productId: scopedProductId,
              page: targetPage,
              limit: limit,
              type: _typeFilter,
            )
          : await _repository.fetchMovements(
              page: targetPage,
              limit: limit,
              type: _typeFilter,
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

  Future<void> setTypeFilter(StockMovementType? value) async {
    _typeFilter = value;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }
}
