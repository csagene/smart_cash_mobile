import 'package:flutter/foundation.dart';

abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// IP Wi-Fi local do computador de desenvolvimento (192.168.1.200).
  static const String localLanHost = '192.168.1.200';

  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://localhost:8080';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://$localLanHost:8080';
    }
    return 'http://localhost:8080';
  }
}
