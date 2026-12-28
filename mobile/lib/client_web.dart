// Fichier : client_web.dart
// Version navigateur du client http.
// Client http propre aux navigateurs
import 'package:http/browser_client.dart';
// Bibliothèque http
import 'package:http/http.dart' as http;

// Navigateur : withCredentials garde la session (JSESSIONID)
// withCredentials = true : le navigateur envoie le cookie de session à chaque requête
http.Client createClient() => BrowserClient()..withCredentials = true;
