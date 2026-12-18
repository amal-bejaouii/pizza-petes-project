import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';
import '../login_page.dart';

// Deconnexion commune a tous les roles
Future<void> deconnecter(BuildContext context) async {
  try {
    await ApiClient.post('/logout');
  } catch (_) {}
  Session.user = null;
  Cart.instance.vider();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginPage()),
    (route) => false,
  );
}

class ProfilTab extends StatelessWidget {
  const ProfilTab({super.key});

  @override
  Widget build(BuildContext context) {
    final u = Session.user ?? {};
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Center(child: Icon(Icons.account_circle, size: 80, color: rouge)),
        Center(
          child: Text('${u['prenom'] ?? ''} ${u['nom'] ?? ''}',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 16),
        ListTile(
            leading: const Icon(Icons.alternate_email),
            title: Text('${u['username'] ?? ''}')),
        ListTile(
            leading: const Icon(Icons.phone),
            title: Text('${u['telephone'] ?? ''}')),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => deconnecter(context),
          icon: const Icon(Icons.logout),
          label: const Text('Se déconnecter'),
        ),
      ],
    );
  }
}
