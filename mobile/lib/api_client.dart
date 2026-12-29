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
  // Emulateur Android : 10.0.2.2 (= le PC)
  static const String base =
      kIsWeb ? 'http://localhost:8080/api' : 'http://192.168.100.12:8080/api';

  // Client http créé une seule fois
  static final http.Client _client = createClient();

  // Token JWT reçu à la connexion (null si personne n'est connecté)
  static String? _token;

  // En-têtes HTTP de chaque requête :
  static Map<String, String> _headers([bool json = false]) => {
        // si on envoie du JSON, on l'indique
        if (json) 'Content-Type': 'application/json',
        // si on est connecté, on envoie le token JWT
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // Garde ou efface le token selon la route appelée
  static http.Response _garder(String path, http.Response r) {
    // Connexion réussie (client, livreur ou admin) : on garde le token reçu
    if (path.startsWith('/login') && ok(r)) {
      // Corps JSON de la réponse
      final d = decode(r);
      // S'il contient un token, on le garde
      if (d is Map && d['token'] is String) _token = d['token'] as String;
    }
    // Déconnexion : on oublie le token
    if (path == '/logout') _token = null;
    // Renvoie la réponse telle quelle
    return r;
  }

  // GET : lit des données...
  static Future<http.Response> get(String path) async =>
      // ... adresse complète = base + chemin
      _garder(path,
          await _client.get(Uri.parse('$base$path'), headers: _headers()));

  // POST : envoie des données...
  static Future<http.Response> post(String path, [Object? body]) async =>
      // ... à cette adresse...
      _garder(path, await _client.post(Uri.parse('$base$path'),
          // ... avec un corps JSON (objet vide par défaut)
          headers: _headers(true), body: jsonEncode(body ?? {})));

  // PUT : modifie des données...
  static Future<http.Response> put(String path, [Object? body]) async =>
      // ... à cette adresse...
      _garder(path, await _client.put(Uri.parse('$base$path'),
          // ... avec un corps JSON
          headers: _headers(true), body: jsonEncode(body ?? {})));

  // DELETE : supprime...
  static Future<http.Response> delete(String path) async => _garder(path,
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
