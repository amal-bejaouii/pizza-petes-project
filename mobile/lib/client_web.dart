import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

// Navigateur : withCredentials garde la session (JSESSIONID)
http.Client createClient() => BrowserClient()..withCredentials = true;
