import 'package:flutter/foundation.dart';

import '../../../core/networking/api_exception.dart';
import '../data/auth_service.dart';
import '../data/auth_session_store.dart';
import '../models/authenticated_user.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required AuthService authService,
    required AuthSessionStore sessionStore,
  })  : _authService = authService,
        _sessionStore = sessionStore {
    _sessionStore.addListener(_onSessionChanged);
  }

  final AuthService _authService;
  final AuthSessionStore _sessionStore;
  bool _isRestored = false;
  bool _isBusy = false;
  String? _errorMessage;

  bool get isRestored => _isRestored;
  bool get isBusy => _isBusy;
  bool get isAuthenticated => _sessionStore.isAuthenticated;
  AuthenticatedUser? get user => _sessionStore.user;
  String? get errorMessage => _errorMessage;

  Future<void> restoreSession() async {
    if (_isRestored) return;
    try {
      await _authService.restoreSession();
    } on AuthPersistenceException catch (error) {
      _errorMessage = error.message;
    } finally {
      _isRestored = true;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String username,
    required String password,
  }) async {
    if (!_isRestored) await restoreSession();
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _authService.login(username: username, password: password);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } on AuthPersistenceException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> logout() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    String? logoutError;
    try {
      await _authService.logout();
    } on ApiException catch (error) {
      logoutError = error.message;
    } on AuthPersistenceException catch (error) {
      logoutError = error.message;
    } finally {
      if (_sessionStore.isAuthenticated) {
        try {
          await _sessionStore.clear();
        } on AuthPersistenceException catch (error) {
          logoutError ??= error.message;
        }
      }
      _errorMessage = logoutError;
      _isBusy = false;
      notifyListeners();
    }
    return logoutError;
  }

  Future<void> handleUnauthorized() async {
    _errorMessage =
        'Sesi login tidak valid atau telah berakhir. Silakan login kembali.';
    try {
      await _sessionStore.clear();
    } on AuthPersistenceException catch (error) {
      _errorMessage = error.message;
    }
    notifyListeners();
  }

  void _onSessionChanged() {
    if (!_isBusy) notifyListeners();
  }

  @override
  void dispose() {
    _sessionStore.removeListener(_onSessionChanged);
    super.dispose();
  }
}
