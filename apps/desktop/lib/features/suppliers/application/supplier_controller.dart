import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/supplier_repository.dart';
import '../models/supplier.dart' as supplier_model;

enum SupplierStatusFilter { all, active, inactive }

class SupplierController extends ChangeNotifier {
  SupplierController({
    required SupplierRepository repository,
    this.limit = 10,
  }) : _repository = repository;

  final SupplierRepository _repository;
  final int limit;

  List<supplier_model.Supplier> _items = [];
  int _total = 0;
  int _page = 1;
  bool _isLoading = false;
  bool _isMutating = false;
  String? _errorMessage;
  String _search = '';
  SupplierStatusFilter _statusFilter = SupplierStatusFilter.all;

  List<supplier_model.Supplier> get items => List.unmodifiable(_items);
  List<supplier_model.Supplier> get filteredItems {
    switch (_statusFilter) {
      case SupplierStatusFilter.active:
        return _items.where((item) => item.isActive).toList(growable: false);
      case SupplierStatusFilter.inactive:
        return _items.where((item) => !item.isActive).toList(growable: false);
      case SupplierStatusFilter.all:
        return List.unmodifiable(_items);
    }
  }

  int get total => _total;
  int get page => _page;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get errorMessage => _errorMessage;
  String get search => _search;
  SupplierStatusFilter get statusFilter => _statusFilter;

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

  void setStatusFilter(SupplierStatusFilter value) {
    _statusFilter = value;
    notifyListeners();
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<bool> create({
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
    String? notes,
  }) {
    return _mutate(
      () => _repository.create(
        name: name,
        phone: phone,
        email: email,
        address: address,
        contactPerson: contactPerson,
        notes: notes,
      ),
    );
  }

  Future<bool> updateSupplier({
    required supplier_model.Supplier supplier,
    required String name,
    String? phone,
    String? email,
    String? address,
    String? contactPerson,
    String? notes,
    required bool isActive,
  }) {
    return _mutate(
      () => _repository.update(
        id: supplier.id,
        name: name,
        phone: phone,
        email: email,
        address: address,
        contactPerson: contactPerson,
        notes: notes,
        isActive: isActive,
      ),
    );
  }

  Future<bool> deactivateSupplier(supplier_model.Supplier supplier) {
    return _mutate(() => _repository.deactivate(supplier.id));
  }

  Future<bool> _mutate(Future<Object?> Function() operation) async {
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
