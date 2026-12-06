import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _prefKey = 'api_base_url';

  static const String remoteConfigUrl = String.fromEnvironment(
    'CONFIG_URL',
    defaultValue:
        'https://raw.githubusercontent.com/Kamalesh37/Attendence_App/main/config.json',
  );

  static const String fallbackBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://placeholder-url.trycloudflare.com',
  );

  static String _baseUrl = _normalize(fallbackBaseUrl);

  static String get baseUrl => _baseUrl;

  static const Duration requestTimeout = Duration(seconds: 30);

  static String _normalize(String raw) {
    var url = raw.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  /// Loads cached URL (if any), then fetches `api_url` from GitHub `config.json`.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_prefKey);
      if (cached != null && cached.trim().isNotEmpty) {
        _baseUrl = _normalize(cached);
      }
    } catch (_) {}

    await refresh();
  }

  /// Fetches the latest `api_url` from GitHub raw `config.json` (cache-busted).
  static Future<bool> refresh() async {
    try {
      final baseUri = Uri.parse(remoteConfigUrl);
      final cacheBustedUri = baseUri.replace(
        queryParameters: {
          ...baseUri.queryParameters,
          't': DateTime.now().millisecondsSinceEpoch.toString(),
        },
      );

      final res = await http
          .get(cacheBustedUri, headers: {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          final apiUrl = decoded['api_url'];
          if (apiUrl is String && apiUrl.trim().isNotEmpty) {
            final normalized = _normalize(apiUrl);
            if (normalized.startsWith('http://') ||
                normalized.startsWith('https://')) {
              _baseUrl = normalized;
              try {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString(_prefKey, normalized);
              } catch (_) {}
              return true;
            }
          }
        }
      }
    } catch (_) {}
    return false;
  }
}
