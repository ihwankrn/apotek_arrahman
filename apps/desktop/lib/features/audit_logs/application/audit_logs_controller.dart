import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/audit_logs_repository.dart';
import '../models/audit_log_entry.dart';

class AuditLogsController extends ChangeNotifier {
  AuditLogsController({required AuditLogsRepository repository, this.limit = 20})
      : _repository = repository;

  final AuditLogsRepository _repository;
  final int limit;

  List<AuditLogEntry> _items = [];
  int _total = 0;
  int _page = 1;
  int _totalPages = 1;
  String _search = '';
  String? _entityFilter;
  String? _actionFilter;
  bool _isLoading = false;
  String? _errorMessage;

  List<AuditLogEntry> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get totalPages => _totalPages;
  String get search => _search;
  String? get entityFilter => _entityFilter;
  String? get actionFilter => _actionFilter;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetchAuditLogs(
        page: page ?? _page,
        limit: limit,
        search: _search,
        entity: _entityFilter,
        action: _actionFilter,
      );
      _items = result.items;
      _total = result.total;
      _page = result.page;
      _totalPages = result.totalPages;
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

  Future<void> setEntityFilter(String? value) async {
    _entityFilter = value;
    await fetch(page: 1);
  }

  Future<void> setActionFilter(String? value) async {
    _actionFilter = value;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > _totalPages || value == _page) return;
    await fetch(page: value);
  }
}
