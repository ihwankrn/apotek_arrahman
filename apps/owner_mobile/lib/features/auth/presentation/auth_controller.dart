import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../models/owner_user.dart';

enum OwnerAuthStatus { initializing, signedOut, signedIn }

class OwnerAuthController extends ChangeNotifier {
  OwnerAuthController(this._auth);

  final OwnerAuthGateway _auth;
  OwnerAuthStatus status = OwnerAuthStatus.initializing;
  OwnerUser? user;
  String? errorMessage;
  bool isSubmitting = false;

  Future<void> initialize() async {
    try {
      final session = await _auth.restoreSession();
      if (session != null && session.user.isOwner) {
        user = session.user;
        status = OwnerAuthStatus.signedIn;
      } else {
        if (session != null) await _auth.clearLocalSession();
        status = OwnerAuthStatus.signedOut;
      }
    } catch (error) {
      errorMessage = _readableError(error);
      status = OwnerAuthStatus.signedOut;
    }
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      user = await _auth.login(username.trim(), password);
      status = OwnerAuthStatus.signedIn;
      return true;
    } catch (error) {
      errorMessage = _readableError(error);
      status = OwnerAuthStatus.signedOut;
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    errorMessage = null;
    try {
      await _auth.logout();
    } catch (error) {
      errorMessage = _readableError(error);
    } finally {
      user = null;
      status = OwnerAuthStatus.signedOut;
      notifyListeners();
    }
  }

  Future<void> expireSession() async {
    try {
      await _auth.clearLocalSession();
      errorMessage = 'Sesi telah berakhir. Silakan masuk kembali.';
    } catch (error) {
      errorMessage =
          'Sesi berakhir, tetapi penyimpanan lokal gagal dibersihkan: '
          '${_readableError(error)}';
    } finally {
      user = null;
      status = OwnerAuthStatus.signedOut;
      notifyListeners();
    }
  }

  String _readableError(Object error) {
    if (error is ApiException) return error.message;
    return 'Terjadi kesalahan saat mengakses sesi. Silakan coba lagi.';
  }
}
