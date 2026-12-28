// Fichier : client_io.dart
// Version téléphone (Android / iOS) du client http.
// Bibliothèque http
import 'package:http/http.dart' as http;

// Android / iOS : client normal (le cookie est gere dans ApiClient)
// Crée un client http normal
http.Client createClient() => http.Client();
