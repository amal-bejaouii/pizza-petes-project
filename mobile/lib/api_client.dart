// Fichier : api_client.dart
// Fonctions communes pour appeler l'API Spring Boot depuis le mobile (GET, POST, PUT, DELETE).
// jsonEncode / jsonDecode
import 'dart:convert';
// kIsWeb : vrai dans un navigateur
import 'package:flutter/foundation.dart' show kIsWeb;
// Bibliothèque http pour les requêtes
import 'package:http/http.dart' as http;
// Choisit le bon client : client_web.dart dans un navigateur, sinon client_io.dart
import 'client_io.dart' if (dart.library.js_interop) 'client_web.dart';

// Classe qui regroupe les appels à l'API
class ApiClient {
  // Chrome : localhost ; emulateur Android : 10.0.2.2 (= le PC)
  // Adresse de base de l'API...
  static const String base =
  // Chrome : localhost ; telephone sur le meme Wi-Fi : adresse IP du PC
  // Adresse de base de l'API...
  static const String base =
      // ... localhost dans le navigateur, 192.168.100.12 (le PC) depuis le téléphone
      kIsWeb ? 'http://localhost:8080/api' : 'http://192.168.100.12:8080/api'; main

  // Client http créé une seule fois
  static final http.Client _client = createClient();

  // Sur mobile on garde nous-memes le cookie de session (JSESSIONID)
  // Cookie de session gardé en mémoire (null au départ)
  static String? _cookie;

  // En-têtes HTTP de chaque requête :
  static Map<String, String> _headers([bool json = false]) => {
        // si on envoie du JSON, on l'indique
        if (json) 'Content-Type': 'application/json',
        // sur téléphone, on renvoie le cookie de session
        if (!kIsWeb && _cookie != null) 'Cookie': _cookie!,
      };

  // Lit le cookie renvoyé par le serveur et le garde
  static http.Response _garder(http.Response r) {
    // Seulement hors navigateur (le navigateur gère le cookie seul)
    if (!kIsWeb) {
      // En-tête Set-Cookie de la réponse
      final raw = r.headers['set-cookie'];
      // S'il existe, on garde la partie JSESSIONID=...
      if (raw != null) _cookie = raw.split(';').first;
    }
    // Renvoie la réponse telle quelle
    return r;
  }

  // GET : lit des données...
  static Future<http.Response> get(String path) async =>
      // ... adresse complète = base + chemin
      _garder(await _client.get(Uri.parse('$base$path'), headers: _headers()));

  // POST : envoie des données...
  static Future<http.Response> post(String path, [Object? body]) async =>
      // ... à cette adresse...
      _garder(await _client.post(Uri.parse('$base$path'),
          // ... avec un corps JSON (objet vide par défaut)
          headers: _headers(true), body: jsonEncode(body ?? {})));

  // PUT : modifie des données...
  static Future<http.Response> put(String path, [Object? body]) async =>
      // ... à cette adresse...
      _garder(await _client.put(Uri.parse('$base$path'),
          // ... avec un corps JSON
          headers: _headers(true), body: jsonEncode(body ?? {})));

  // DELETE : supprime...
  static Future<http.Response> delete(String path) async => _garder(
      // ... à cette adresse
      await _client.delete(Uri.parse('$base$path'), headers: _headers()));

  // Decode le corps JSON (UTF-8)
  // Transforme le corps de la réponse en objet Dart
  static dynamic decode(http.Response r) {
    // Corps vide : rien à lire
    if (r.bodyBytes.isEmpty) return null;
    // try : le corps peut ne pas être du JSON
    try {
      // Décode le texte UTF-8 (accents) puis le JSON
      return jsonDecode(utf8.decode(r.bodyBytes));
    // Erreur de lecture...
    } catch (_) {
      // ... on renvoie null
      return null;
    }
  }

  // Vrai si le code HTTP est un succès (200 à 299)
  static bool ok(http.Response r) => r.statusCode >= 200 && r.statusCode < 300;

  // Message d'erreur renvoye par le backend
  // Renvoie le message d'erreur à afficher
  static String erreur(http.Response r) {
    // Corps décodé
    final d = decode(r);
    // Si c'est un objet avec un message non vide...
    if (d is Map && d['message'] != null && '${d['message']}'.isNotEmpty) {
      // ... on renvoie ce message
      return '${d['message']}';
    }
    // Sinon : « Erreur » + code HTTP
    return 'Erreur ${r.statusCode}';
  }

}
