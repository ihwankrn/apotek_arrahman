import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../../products/models/product.dart';
import '../../suppliers/models/supplier.dart';
import '../data/purchase_repository.dart';
import '../models/purchase.dart';

class PurchaseController extends ChangeNotifier {
  PurchaseController({
    required PurchaseRepository repository,
    this.limit = 10,
  }) : _repository = repository;

  final PurchaseRepository _repository;
  final int limit;

  List<Purchase> _items = [];
  int _total = 0;
  int _page = 1;
  PurchaseStatus? _statusFilter;
  int? _supplierIdFilter;
  String _search = '';

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _submitError;

  List<Supplier> _suppliers = [];
  bool _isLoadingSuppliers = false;
  String? _suppliersError;

  List<Purchase> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);
  PurchaseStatus? get statusFilter => _statusFilter;
  int? get supplierIdFilter => _supplierIdFilter;
  String get search => _search;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get submitError => _submitError;

  List<Supplier> get suppliers => List.unmodifiable(_suppliers);
  bool get isLoadingSuppliers => _isLoadingSuppliers;
  String? get suppliersError => _suppliersError;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final targetPage = page ?? _page;
      final result = await _repository.fetchPurchases(
        page: targetPage,
        limit: limit,
        status: _statusFilter,
        supplierId: _supplierIdFilter,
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

  Future<void> loadSuppliers({bool retry = false}) async {
    if (_isLoadingSuppliers || (_suppliers.isNotEmpty && !retry)) return;
    _isLoadingSuppliers = true;
    _suppliersError = null;
    notifyListeners();
    try {
      _suppliers = await _repository.fetchActiveSuppliers();
    } on ApiException catch (error) {
      _suppliersError = error.message;
    } finally {
      _isLoadingSuppliers = false;
      notifyListeners();
    }
  }

  Future<List<Product>> searchProducts(String query) {
    return _repository.fetchActiveProducts(search: query);
  }

  Future<void> setSearch(String value) async {
    _search = value;
    await fetch(page: 1);
  }

  Future<void> setStatusFilter(PurchaseStatus? value) async {
    _statusFilter = value;
    await fetch(page: 1);
  }

  Future<void> setSupplierIdFilter(int? value) async {
    _supplierIdFilter = value;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<Purchase?> createPurchase({
    String? purchaseNumber,
    required int supplierId,
    String? notes,
    required List<Map<String, dynamic>> items,
  }) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();
    try {
      final created = await _repository.createPurchase(
        purchaseNumber: purchaseNumber,
        supplierId: supplierId,
        notes: notes,
        items: items,
      );
      await fetch(page: 1);
      return created;
    } on ApiException catch (error) {
      _submitError = error.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<Purchase?> receivePurchase(String id) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();
    try {
      final received = await _repository.receivePurchase(id);
      await fetch(page: _page);
      return received;
    } on ApiException catch (error) {
      _submitError = error.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<Purchase?> cancelPurchase(String id) async {
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();
    try {
      final cancelled = await _repository.cancelPurchase(id);
      await fetch(page: _page);
      return cancelled;
    } on ApiException catch (error) {
      _submitError = error.message;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<Purchase?> fetchDetail(String id) async {
    try {
      return await _repository.fetchPurchaseById(id);
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }
}
