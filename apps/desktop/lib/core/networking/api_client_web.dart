import 'package:http/http.dart' as http;

import 'api_config.dart';

http.Client createPlatformHttpClient(ApiConfig config) {
  return http.Client();
}

bool isPlatformConnectionException(Object error) => false;

// Browsers expose CORS failures and network failures as the same client error.
bool isBrowserRequestException(Object error) => error is http.ClientException;
