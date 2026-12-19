import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../../products/models/product.dart';
import '../data/batches_repository.dart';
import '../models/product_batch.dart';

class BatchesController extends ChangeNotifier {
  BatchesController({required BatchesRepository repository, this.limit = 15})
      : _repository = repository;

  final BatchesRepository _repository;
  final int limit;

  List<ProductBatchItem> _items = [];
  BatchAlertsSummary? _summary;
  int _total = 0;
  int _page = 1;
  int _totalPages = 1;
  String _search = '';
  String? _statusFilter;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _submitError;

  List<ProductBatchItem> get items => List.unmodifiable(_items);
  BatchAlertsSummary? get summary => _summary;
  int get total => _total;
  int get page => _page;
  int get totalPages => _totalPages;
  String get search => _search;
  String? get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get submitError => _submitError;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repository.fetchBatches(
          page: page ?? _page,
          limit: limit,
          search: _search,
          status: _statusFilter,
        ),
        _repository.fetchSummary(),
      ]);
      final paginated = results[0] as PaginatedBatches;
      _summary = results[1] as BatchAlertsSummary;
      _items = paginated.items;
      _total = paginated.total;
      _page = paginated.page;
      _totalPages = paginated.totalPages;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isLoading = false;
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

  Future<void> setStatusFilter(String? status) async {
    _statusFilter = status;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > _totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<bool> createBatch({
    required String productId,
    required String batchNumber,
    required DateTime expiryDate,
    required int initialQuantity,
    double? purchasePrice,
    String? notes,
  }) {
    return _runSubmit(() async {
      await _repository.createBatch(
        productId: productId,
        batchNumber: batchNumber,
        expiryDate: expiryDate,
        initialQuantity: initialQuantity,
        purchasePrice: purchasePrice,
        notes: notes,
      );
      await fetch(page: 1);
    });
  }

  Future<bool> updateBatch({
    required String id,
    DateTime? expiryDate,
    int? remainingQuantity,
    String? notes,
    bool? isActive,
  }) {
    return _runSubmit(() async {
      await _repository.updateBatch(
        id: id,
        expiryDate: expiryDate,
        remainingQuantity: remainingQuantity,
        notes: notes,
        isActive: isActive,
      );
      await fetch();
    });
  }

  Future<bool> _runSubmit(Future<void> Function() action) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiException catch (error) {
      _submitError = error.message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
