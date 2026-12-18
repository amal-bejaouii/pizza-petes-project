import 'package:http/http.dart' as http;

// Android / iOS : client normal (le cookie est gere dans ApiClient)
http.Client createClient() => http.Client();
