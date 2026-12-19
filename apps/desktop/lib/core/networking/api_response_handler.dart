import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

class ApiResponseHandler {
  const ApiResponseHandler._();

  static Object? parse(http.Response response) {
    final isSuccessful =
        response.statusCode >= 200 && response.statusCode < 300;
    Object? payload;

    if (response.body.trim().isNotEmpty) {
      try {
        payload = jsonDecode(response.body);
      } on FormatException {
        if (isSuccessful) {
          throw const ApiException(
            kind: ApiExceptionKind.invalidResponse,
            message:
                'Server mengirimkan respons dengan format yang tidak valid.',
          );
        }
      }
    }

    if (!isSuccessful) {
      throw _exceptionForStatus(response.statusCode, payload);
    }

    return payload;
  }

  static ApiException _exceptionForStatus(int statusCode, Object? payload) {
    final backendMessage = _readBackendMessage(payload);
    switch (statusCode) {
      case 400:
        return ApiException(
          kind: ApiExceptionKind.badRequest,
          statusCode: statusCode,
          message:
              backendMessage ?? 'Permintaan tidak valid. Periksa kembali data.',
        );
      case 401:
        return ApiException(
          kind: ApiExceptionKind.unauthorized,
          statusCode: statusCode,
          message:
              'Sesi login tidak valid atau telah berakhir. Silakan login kembali.',
        );
      case 403:
        return ApiException(
          kind: ApiExceptionKind.forbidden,
          statusCode: statusCode,
          message:
              'Akun ini tidak memiliki izin untuk melakukan tindakan tersebut.',
        );
      case 404:
        return ApiException(
          kind: ApiExceptionKind.notFound,
          statusCode: statusCode,
          message: backendMessage ?? 'Data atau alamat API tidak ditemukan.',
        );
      default:
        if (statusCode >= 500) {
          return ApiException(
            kind: ApiExceptionKind.server,
            statusCode: statusCode,
            message:
                'Server sedang mengalami gangguan. Coba kembali beberapa saat lagi.',
          );
        }
        return ApiException(
          kind: ApiExceptionKind.http,
          statusCode: statusCode,
          message: backendMessage ?? 'Permintaan gagal (HTTP $statusCode).',
        );
    }
  }

  static String? _readBackendMessage(Object? payload) {
    if (payload is! Map) return null;
    final message = payload['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message;
    }
    if (message is List) {
      final messages = message.whereType<String>().toList();
      if (messages.isNotEmpty) return messages.join('\n');
    }
    return null;
  }
}
