// Fichier : client_io.dart
// Version téléphone (Android / iOS) du client http.
// Bibliothèque http
import 'package:http/http.dart' as http;

// Android / iOS : client http normal (le token JWT est ajouté par ApiClient dans l'en-tête Authorization)
// Crée un client http normal
http.Client createClient() => http.Client();
