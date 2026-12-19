import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client_web.dart' if (dart.library.io) 'api_client_io.dart'
    as platform_client;
import 'api_config.dart';
import 'api_exception.dart';
import 'api_response_handler.dart';

class ApiClient {
  factory ApiClient({
    ApiConfig? config,
    http.Client? client,
    Future<String?> Function()? accessTokenProvider,
    Future<void> Function()? onUnauthorized,
  }) {
    final effectiveConfig = config ?? ApiConfig.fromEnvironment();
    return ApiClient._(
      config: effectiveConfig,
      client:
          client ?? platform_client.createPlatformHttpClient(effectiveConfig),
      accessTokenProvider: accessTokenProvider,
      onUnauthorized: onUnauthorized,
    );
  }

  ApiClient._({
    required this.config,
    required http.Client client,
    required Future<String?> Function()? accessTokenProvider,
    required Future<void> Function()? onUnauthorized,
  })  : _client = client,
        _accessTokenProvider = accessTokenProvider,
        _onUnauthorized = onUnauthorized;

  final ApiConfig config;
  final http.Client _client;
  final Future<String?> Function()? _accessTokenProvider;
  final Future<void> Function()? _onUnauthorized;

  Future<Object?> get(
    String path, {
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    String? accessToken,
    bool requiresAuth = true,
  }) {
    return _send(
      'GET',
      path,
      queryParameters: queryParameters,
      headers: headers,
      accessToken: accessToken,
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
    String? accessToken,
    bool requiresAuth = true,
  }) {
    return _send(
      'POST',
      path,
      body: body,
      headers: headers,
      accessToken: accessToken,
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
    String? accessToken,
    bool requiresAuth = true,
  }) {
    return _send(
      'PUT',
      path,
      body: body,
      headers: headers,
      accessToken: accessToken,
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> patch(
    String path, {
    Object? body,
    Map<String, String>? headers,
    String? accessToken,
    bool requiresAuth = true,
  }) {
    return _send(
      'PATCH',
      path,
      body: body,
      headers: headers,
      accessToken: accessToken,
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> delete(
    String path, {
    Object? body,
    Map<String, String>? headers,
    String? accessToken,
    bool requiresAuth = true,
  }) {
    return _send(
      'DELETE',
      path,
      body: body,
      headers: headers,
      accessToken: accessToken,
      requiresAuth: requiresAuth,
    );
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    String? accessToken,
    bool requiresAuth = true,
  }) async {
    final requestToken = accessToken ??
        (requiresAuth ? await _accessTokenProvider?.call() : null);
    final request = http.Request(
      method,
      _buildUri(path, queryParameters),
    );
    request.headers.addAll({
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (requestToken != null && requestToken.isNotEmpty)
        'Authorization': 'Bearer $requestToken',
      ...?headers,
    });
    if (body != null) request.body = jsonEncode(body);

    try {
      final streamedResponse =
          await _client.send(request).timeout(config.receiveTimeout);
      final response = await http.Response.fromStream(streamedResponse)
          .timeout(config.receiveTimeout);
      return ApiResponseHandler.parse(response);
    } on ApiException catch (error) {
      if (error.kind == ApiExceptionKind.unauthorized &&
          requestToken != null &&
          requestToken.isNotEmpty) {
        await _onUnauthorized?.call();
      }
      rethrow;
    } on TimeoutException catch (error) {
      throw ApiException(
        kind: ApiExceptionKind.timeout,
        message:
            'Waktu koneksi ke server habis. Periksa jaringan, lalu coba lagi.',
        cause: error,
      );
    } on http.ClientException catch (error) {
      if (platform_client.isBrowserRequestException(error)) {
        throw ApiException(
          kind: ApiExceptionKind.corsOrConnection,
          message:
              'Browser tidak dapat mengakses API. Periksa CORS_ORIGINS untuk origin Flutter Web dan koneksi ke server; browser tidak membedakan kedua penyebab ini.',
          cause: error,
        );
      }
      throw ApiException(
        kind: ApiExceptionKind.connection,
        message:
            'Backend tidak dapat dihubungi. Periksa server dan alamat API.',
        cause: error,
      );
    } catch (error) {
      if (platform_client.isPlatformConnectionException(error)) {
        throw ApiException(
          kind: ApiExceptionKind.connection,
          message:
              'Backend tidak dapat dihubungi. Periksa server dan alamat API.',
          cause: error,
        );
      }
      rethrow;
    }
  }

  Uri _buildUri(String path, Map<String, String>? queryParameters) {
    final normalizedPath = path.replaceFirst(RegExp(r'^/+'), '');
    final basePath = config.baseUri.path;
    return config.baseUri.replace(
      path: '$basePath/$normalizedPath',
      queryParameters: queryParameters == null || queryParameters.isEmpty
          ? null
          : queryParameters,
    );
  }

  void close() => _client.close();
}
