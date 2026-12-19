import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/models/owner_user.dart';

class OwnerSession {
  const OwnerSession({required this.accessToken, required this.user});

  final String accessToken;
  final OwnerUser user;
}

abstract interface class OwnerSessionStore {
  Future<OwnerSession?> read();
  Future<void> write(OwnerSession session);
  Future<void> clear();
}

class SecureOwnerSessionStore implements OwnerSessionStore {
  SecureOwnerSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _sessionKey = 'owner_mobile.session.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<OwnerSession?> read() async {
    final encoded = await _storage.read(key: _sessionKey);
    if (encoded == null) return null;

    try {
      final json = jsonDecode(encoded);
      if (json is! Map<String, dynamic> ||
          json['accessToken'] is! String ||
          json['user'] is! Map<String, dynamic>) {
        await clear();
        return null;
      }
      return OwnerSession(
        accessToken: json['accessToken'] as String,
        user: OwnerUser.fromJson(json['user'] as Map<String, dynamic>),
      );
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(OwnerSession session) {
    return _storage.write(
      key: _sessionKey,
      value: jsonEncode({
        'accessToken': session.accessToken,
        'user': session.user.toJson(),
      }),
    );
  }

  @override
  Future<void> clear() => _storage.delete(key: _sessionKey);
}
