// Fichier : client_web.dart
// Version navigateur du client http (quand l'application Flutter tourne dans Chrome, port 5174).
// Client http propre aux navigateurs
import 'package:http/browser_client.dart';
// Bibliothèque http
import 'package:http/http.dart' as http;

// Navigateur : crée le client http utilisé par ApiClient.
// Le token JWT n'est pas géré ici : ApiClient l'ajoute lui-même dans l'en-tête
// "Authorization: Bearer <token>" de chaque requête.
// withCredentials = true : autorise les requêtes vers le serveur (port 8080) avec identifiants ;
// ce n'est plus indispensable avec JWT, mais c'est sans risque et accepté par le CORS du serveur.
http.Client createClient() => BrowserClient()..withCredentials = true;
