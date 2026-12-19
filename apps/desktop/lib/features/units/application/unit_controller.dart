import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/unit_repository.dart';
import '../models/unit.dart' as unit_model;

enum UnitStatusFilter { all, active, inactive }

class UnitController extends ChangeNotifier {
  UnitController({
    required UnitRepository repository,
    this.limit = 10,
  }) : _repository = repository;

  final UnitRepository _repository;
  final int limit;

  List<unit_model.Unit> _items = [];
  int _total = 0;
  int _page = 1;
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _search = '';
  UnitStatusFilter _statusFilter = UnitStatusFilter.all;

  List<unit_model.Unit> get items => List.unmodifiable(_items);
  List<unit_model.Unit> get filteredItems {
    switch (_statusFilter) {
      case UnitStatusFilter.active:
        return _items.where((unit) => unit.isActive).toList(growable: false);
      case UnitStatusFilter.inactive:
        return _items.where((unit) => !unit.isActive).toList(growable: false);
      case UnitStatusFilter.all:
        return List.unmodifiable(_items);
    }
  }

  int get total => _total;
  int get page => _page;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  UnitStatusFilter get statusFilter => _statusFilter;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetch(
        page: page ?? _page,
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

  void setStatusFilter(UnitStatusFilter value) {
    _statusFilter = value;
    notifyListeners();
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<bool> create({
    required String name,
    required String symbol,
  }) {
    return _mutate(
      () => _repository.create(name: name, symbol: symbol),
    );
  }

  Future<bool> updateUnit({
    required unit_model.Unit unit,
    required String name,
    required String symbol,
    required bool isActive,
  }) {
    return _mutate(
      () => _repository.update(
        id: unit.id,
        name: name,
        symbol: symbol,
        isActive: isActive,
      ),
    );
  }

  Future<bool> deactivateUnit(unit_model.Unit unit) {
    return _mutate(() => _repository.deactivate(unit.id));
  }

  Future<bool> _mutate(Future<unit_model.Unit> Function() operation) async {
    _isMutating = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await operation();
      await fetch(page: _page);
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
