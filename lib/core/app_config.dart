import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig._();

  static final apiBaseUri = _resolveApiBaseUri();

  static Uri _resolveApiBaseUri() {
    const configuredUri = String.fromEnvironment('API_BASE_URL');
    if (configuredUri.isNotEmpty) return Uri.parse(configuredUri);

    if (kIsWeb) {
      return Uri(
        scheme: Uri.base.scheme,
        host: Uri.base.host,
        port: Uri.base.hasPort ? Uri.base.port : 8000,
      );
    }

    return Uri.parse('http://127.0.0.1:8000/');
  }
}
