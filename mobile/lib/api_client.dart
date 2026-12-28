import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'client_io.dart' if (dart.library.js_interop) 'client_web.dart';

class ApiClient {
  // Chrome : localhost ; emulateur Android : 10.0.2.2 (= le PC)
  static const String base =
      kIsWeb ? 'http://localhost:8080/api' : 'http://192.168.100.12:8080/api';

  static final http.Client _client = createClient();

  // Sur mobile on garde nous-memes le cookie de session (JSESSIONID)
  static String? _cookie;

  static Map<String, String> _headers([bool json = false]) => {
        if (json) 'Content-Type': 'application/json',
        if (!kIsWeb && _cookie != null) 'Cookie': _cookie!,
      };

  static http.Response _garder(http.Response r) {
    if (!kIsWeb) {
      final raw = r.headers['set-cookie'];
      if (raw != null) _cookie = raw.split(';').first;
    }
    return r;
  }

  static Future<http.Response> get(String path) async =>
      _garder(await _client.get(Uri.parse('$base$path'), headers: _headers()));

  static Future<http.Response> post(String path, [Object? body]) async =>
      _garder(await _client.post(Uri.parse('$base$path'),
          headers: _headers(true), body: jsonEncode(body ?? {})));

  static Future<http.Response> put(String path, [Object? body]) async =>
      _garder(await _client.put(Uri.parse('$base$path'),
          headers: _headers(true), body: jsonEncode(body ?? {})));

  static Future<http.Response> delete(String path) async => _garder(
      await _client.delete(Uri.parse('$base$path'), headers: _headers()));

  // Decode le corps JSON (UTF-8)
  static dynamic decode(http.Response r) {
    if (r.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  static bool ok(http.Response r) => r.statusCode >= 200 && r.statusCode < 300;

  // Message d'erreur renvoye par le backend
  static String erreur(http.Response r) {
    final d = decode(r);
    if (d is Map && d['message'] != null && '${d['message']}'.isNotEmpty) {
      return '${d['message']}';
    }
    return 'Erreur ${r.statusCode}';
  }

}
