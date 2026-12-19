enum ApiExceptionKind {
  connection,
  corsOrConnection,
  timeout,
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  server,
  http,
  invalidResponse,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final ApiExceptionKind kind;
  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => message;
}
