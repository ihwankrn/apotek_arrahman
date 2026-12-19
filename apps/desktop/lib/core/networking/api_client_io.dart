import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'api_config.dart';

http.Client createPlatformHttpClient(ApiConfig config) {
  final nativeClient = HttpClient()
    ..connectionTimeout = config.connectionTimeout;
  return IOClient(nativeClient);
}

bool isPlatformConnectionException(Object error) => error is SocketException;

bool isBrowserRequestException(Object error) => false;
