import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef AccessTokenProvider = Future<String?> Function();
typedef UnauthorizedHandler = Future<void> Function();

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required String baseUrl,
    required AccessTokenProvider accessTokenProvider,
    http.Client? client,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 15),
  })  : _baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
        _accessTokenProvider = accessTokenProvider,
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final String _baseUrl;
  final AccessTokenProvider _accessTokenProvider;
  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;
  UnauthorizedHandler? onUnauthorized;

  Future<Object?> get(
    String path, {
    Map<String, String> query = const {},
  }) {
    return _send('GET', path, query: query);
  }

  Future<Object?> post(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send('POST', path, body: body, authenticated: authenticated);
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String> query = const {},
    bool authenticated = true,
  }) async {
    final uri = Uri.parse('$_baseUrl/${path.replaceFirst(RegExp(r'^/+'), '')}')
        .replace(queryParameters: query.isEmpty ? null : query);
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await _accessTokenProvider();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    late http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'Waktu koneksi ke server habis. Periksa jaringan dan alamat API.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Server tidak dapat dihubungi. Periksa jaringan dan alamat API.',
      );
    }

    Object? payload;
    if (response.body.trim().isNotEmpty) {
      try {
        payload = jsonDecode(response.body);
      } on FormatException {
        throw const ApiException('Server mengirim respons yang tidak valid.');
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = _messageFrom(payload) ??
          'Permintaan gagal dengan kode HTTP ${response.statusCode}.';
      if (response.statusCode == 401) {
        await onUnauthorized?.call();
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
    return payload;
  }

  String? _messageFrom(Object? payload) {
    if (payload is! Map<String, dynamic>) return null;
    final message = payload['message'];
    if (message is String && message.isNotEmpty) return message;
    if (message is List) return message.whereType<String>().join(', ');
    return null;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}
