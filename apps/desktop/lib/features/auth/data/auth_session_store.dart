import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/authenticated_user.dart';

typedef SharedPreferencesLoader = Future<SharedPreferences> Function();

class AuthPersistenceException implements Exception {
  const AuthPersistenceException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class AuthSessionStore extends ChangeNotifier {
  AuthSessionStore({SharedPreferencesLoader? preferencesLoader})
      : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  static const accessTokenKey = 'auth.accessToken';
  static const userKey = 'auth.user';

  final SharedPreferencesLoader _preferencesLoader;
  Future<SharedPreferences>? _preferencesFuture;
  Future<void>? _restoreFuture;
  String? _accessToken;
  AuthenticatedUser? _user;
  bool _isRestored = false;

  String? get accessToken => _accessToken;
  AuthenticatedUser? get user => _user;
  bool get isRestored => _isRestored;
  bool get isAuthenticated =>
      _isRestored && _accessToken != null && _user != null;

  Future<void> restore() => _restoreFuture ??= _restore();

  Future<void> _restore() async {
    final preferences = await _getPreferences();
    final savedToken = preferences.getString(accessTokenKey);
    final savedUser = preferences.getString(userKey);

    if (savedToken == null || savedToken.isEmpty || savedUser == null) {
      await _removeStoredSession(preferences);
      _finishRestore();
      return;
    }

    try {
      final user = AuthenticatedUser.fromJson(jsonDecode(savedUser));
      _accessToken = savedToken;
      _user = user;
    } on FormatException {
      await _removeStoredSession(preferences);
    }
    _finishRestore();
  }

  Future<void> saveSession({
    required String accessToken,
    required AuthenticatedUser user,
  }) async {
    if (accessToken.isEmpty) {
      throw ArgumentError.value(accessToken, 'accessToken');
    }

    final preferences = await _getPreferences();
    try {
      final userSaved =
          await preferences.setString(userKey, jsonEncode(user.toJson()));
      if (!userSaved) {
        throw const AuthPersistenceException(
          'Data pengguna tidak dapat disimpan di perangkat ini.',
        );
      }

      final tokenSaved =
          await preferences.setString(accessTokenKey, accessToken);
      if (!tokenSaved) {
        await preferences.remove(userKey);
        throw const AuthPersistenceException(
          'Token login tidak dapat disimpan di perangkat ini.',
        );
      }
    } on PlatformException catch (error) {
      throw AuthPersistenceException(
        'Sesi login tidak dapat disimpan di perangkat ini.',
        cause: error,
      );
    }

    _accessToken = accessToken;
    _user = user;
    _isRestored = true;
    notifyListeners();
  }

  Future<void> clear() async {
    _accessToken = null;
    _user = null;
    _isRestored = true;
    notifyListeners();

    final preferences = await _getPreferences();
    await _removeStoredSession(preferences);
  }

  Future<SharedPreferences> _getPreferences() async {
    try {
      return await (_preferencesFuture ??= _preferencesLoader());
    } on PlatformException catch (error) {
      throw AuthPersistenceException(
        'Penyimpanan sesi tidak tersedia.',
        cause: error,
      );
    }
  }

  Future<void> _removeStoredSession(SharedPreferences preferences) async {
    try {
      await preferences.remove(accessTokenKey);
      await preferences.remove(userKey);
    } on PlatformException catch (error) {
      throw AuthPersistenceException(
        'Data sesi lokal tidak dapat dihapus.',
        cause: error,
      );
    }
  }

  void _finishRestore() {
    _isRestored = true;
    notifyListeners();
  }
}
