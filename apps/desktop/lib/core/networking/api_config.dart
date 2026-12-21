class ApiConfig {
  factory ApiConfig.fromEnvironment() {
    const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    return ApiConfig(
      baseUrl:
          configuredBaseUrl.isEmpty ? developmentBaseUrl : configuredBaseUrl,
    );
  }

  ApiConfig({
    required String baseUrl,
    this.connectionTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 35),
  }) : baseUrl = _normalizeBaseUrl(baseUrl) {
    if (connectionTimeout <= Duration.zero) {
      throw ArgumentError.value(connectionTimeout, 'connectionTimeout');
    }
    if (receiveTimeout <= Duration.zero) {
      throw ArgumentError.value(receiveTimeout, 'receiveTimeout');
    }
  }

  static const developmentBaseUrl = 'http://localhost:3000/api/v1';

  final String baseUrl;
  final Duration connectionTimeout;
  final Duration receiveTimeout;

  Uri get baseUri => Uri.parse(baseUrl);

  static String _normalizeBaseUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError.value(value, 'baseUrl', 'Must be an HTTP(S) URL.');
    }

    final normalizedPath = uri.path.replaceFirst(RegExp(r'/+$'), '');
    return uri.replace(path: normalizedPath).toString();
  }
}
