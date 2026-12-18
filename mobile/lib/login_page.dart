import 'package:flutter/material.dart';
import 'admin/admin_home.dart';
import 'api_client.dart';
import 'client/client_home.dart';
import 'common.dart';
import 'livreur/livreur_home.dart';
import 'signup_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _telephone = TextEditingController();
  final _password = TextEditingController();
  String _role = 'CLIENT';
  String? _erreur;
  bool _chargement = false;

  static const _chemins = {
    'CLIENT': '/login',
    'LIVREUR': '/login/livreur',
    'ADMIN': '/login/admin',
  };

  Future<void> _connexion() async {
    setState(() {
      _erreur = null;
      _chargement = true;
    });

    try {
      final r = await ApiClient.post(_chemins[_role]!, {
        'telephone': _telephone.text,
        'password': _password.text,
      });

      if (!mounted) return;

      if (ApiClient.ok(r)) {
        Session.user = Map<String, dynamic>.from(ApiClient.decode(r));
        Session.role = _role;

        final Widget page = switch (_role) {
          'LIVREUR' => const LivreurHome(),
          'ADMIN' => const AdminHome(),
          _ => const ClientHome(),
        };

        Navigator.of(context)
            .pushReplacement(MaterialPageRoute(builder: (_) => page));
      } else {
        setState(() => _erreur = ApiClient.erreur(r));
      }
    } catch (e) {
      setState(() => _erreur = 'Impossible de contacter le serveur');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🍕', style: TextStyle(fontSize: 56)),
                  const Text(
                    "Pizza Pete's",
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: rouge),
                  ),
                  const SizedBox(height: 20),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'CLIENT', label: Text('Client')),
                      ButtonSegment(value: 'LIVREUR', label: Text('Livreur')),
                      ButtonSegment(value: 'ADMIN', label: Text('Admin')),
                    ],
                    selected: {_role},
                    onSelectionChanged: (s) => setState(() => _role = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _telephone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Téléphone'),
                  ),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _connexion(),
                    decoration:
                        const InputDecoration(labelText: 'Mot de passe'),
                  ),
                  const SizedBox(height: 16),
                  if (_erreur != null)
                    Text(_erreur!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _chargement ? null : _connexion,
                      child: Text(_chargement ? '...' : 'Se connecter'),
                    ),
                  ),
                  if (_role == 'CLIENT')
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const SignupPage())),
                      child: const Text('Créer un compte'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
