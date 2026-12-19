import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/sale_repository.dart';
import '../models/sale.dart';

class SalesHistoryController extends ChangeNotifier {
  SalesHistoryController({
    required SaleRepository repository,
    this.limit = 10,
  }) : _repository = repository;

  final SaleRepository _repository;
  final int limit;

  List<Sale> _items = [];
  int _total = 0;
  int _page = 1;
  String _search = '';
  PaymentMethod? _paymentMethod;
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoading = false;
  String? _errorMessage;

  List<Sale> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get totalPages =>
      _total == 0 ? 1 : ((_total + limit - 1) ~/ limit).clamp(1, 999999);
  String get search => _search;
  PaymentMethod? get paymentMethod => _paymentMethod;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetchSales(
        page: page ?? _page,
        limit: limit,
        paymentMethod: _paymentMethod,
        search: _search,
        startDate: _startDate,
        endDate: _endDate,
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

  Future<void> setPaymentMethod(PaymentMethod? method) async {
    _paymentMethod = method;
    await fetch(page: 1);
  }

  Future<void> setDateRange(DateTime? start, DateTime? end) async {
    _startDate = start;
    _endDate = end;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<Sale?> fetchDetail(String id) async {
    try {
      return await _repository.fetchSaleById(id);
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }

  Future<Sale?> voidSale({required String id, String? reason}) async {
    _errorMessage = null;
    try {
      final updated = await _repository.voidSale(id: id, reason: reason);
      await fetch();
      return updated;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }
}
