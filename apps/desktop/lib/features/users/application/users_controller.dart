import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/users_repository.dart';
import '../models/user_account.dart';

class UsersController extends ChangeNotifier {
  UsersController({required UsersRepository repository, this.limit = 15})
      : _repository = repository;

  final UsersRepository _repository;
  final int limit;

  List<UserAccount> _items = [];
  int _total = 0;
  int _page = 1;
  int _totalPages = 1;
  String _search = '';
  String? _roleFilter;
  bool? _isActiveFilter;
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _submitError;

  List<UserAccount> get items => List.unmodifiable(_items);
  int get total => _total;
  int get page => _page;
  int get totalPages => _totalPages;
  String get search => _search;
  String? get roleFilter => _roleFilter;
  bool? get isActiveFilter => _isActiveFilter;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get submitError => _submitError;

  Future<void> fetch({int? page}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetchUsers(
        page: page ?? _page,
        limit: limit,
        search: _search,
        role: _roleFilter,
        isActive: _isActiveFilter,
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

  Future<void> setRoleFilter(String? role) async {
    _roleFilter = role;
    await fetch(page: 1);
  }

  Future<void> setStatusFilter(bool? isActive) async {
    _isActiveFilter = isActive;
    await fetch(page: 1);
  }

  Future<void> changePage(int value) async {
    if (value < 1 || value > _totalPages || value == _page) return;
    await fetch(page: value);
  }

  Future<bool> createUser({
    required String username,
    required String password,
    required String fullName,
    required String role,
  }) async {
    return _runSubmit(() async {
      await _repository.createUser(
        username: username,
        password: password,
        fullName: fullName,
        role: role,
      );
      await fetch(page: 1);
    });
  }

  Future<bool> updateUser({
    required String id,
    required String fullName,
    required String role,
  }) async {
    return _runSubmit(() async {
      await _repository.updateUser(id: id, fullName: fullName, role: role);
      await fetch();
    });
  }

  Future<bool> toggleStatus(UserAccount user) async {
    return _runSubmit(() async {
      await _repository.updateUserStatus(
        id: user.id,
        isActive: !user.isActive,
      );
      await fetch();
    });
  }

  Future<bool> resetPassword({
    required String id,
    required String newPassword,
  }) async {
    return _runSubmit(() async {
      await _repository.resetPassword(id: id, newPassword: newPassword);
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
