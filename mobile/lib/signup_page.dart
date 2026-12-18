import 'package:flutter/material.dart';
import 'api_client.dart';
import 'common.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _username = TextEditingController();
  final _telephone = TextEditingController();
  final _password = TextEditingController();
  String? _erreur;
  bool _chargement = false;

  Future<void> _inscription() async {
    setState(() {
      _erreur = null;
      _chargement = true;
    });

    try {
      final r = await ApiClient.post('/signup', {
        'nom': _nom.text,
        'prenom': _prenom.text,
        'username': _username.text,
        'telephone': _telephone.text,
        'password': _password.text,
      });

      if (!mounted) return;

      if (ApiClient.ok(r)) {
        toast(context, 'Inscription réussie, connectez-vous');
        Navigator.of(context).pop();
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
      appBar: AppBar(title: const Text('Créer un compte')),
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  TextField(
                      controller: _nom,
                      decoration: const InputDecoration(labelText: 'Nom')),
                  TextField(
                      controller: _prenom,
                      decoration: const InputDecoration(labelText: 'Prénom')),
                  TextField(
                      controller: _username,
                      decoration:
                          const InputDecoration(labelText: "Nom d'utilisateur")),
                  TextField(
                      controller: _telephone,
                      keyboardType: TextInputType.phone,
                      decoration:
                          const InputDecoration(labelText: 'Téléphone')),
                  TextField(
                      controller: _password,
                      obscureText: true,
                      decoration:
                          const InputDecoration(labelText: 'Mot de passe')),
                  const SizedBox(height: 16),
                  if (_erreur != null)
                    Text(_erreur!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _chargement ? null : _inscription,
                      child: Text(_chargement ? '...' : "S'inscrire"),
                    ),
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
