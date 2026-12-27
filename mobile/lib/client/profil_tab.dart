import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';
import '../accueil_page.dart';

// Deconnexion commune a tous les roles
Future<void> deconnecter(BuildContext context) async {
  try {
    await ApiClient.post('/logout');
  } catch (_) {}
  Session.user = null;
  Cart.instance.vider();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const AccueilPage()),
    (route) => false,
  );
}

class ProfilTab extends StatefulWidget {
  const ProfilTab({super.key});

  @override
  State<ProfilTab> createState() => _ProfilTabState();
}

class _ProfilTabState extends State<ProfilTab> {
  // US07 : modifier ses informations personnelles
  Future<void> _modifier() async {
    final u = Session.user ?? {};
    final nom = TextEditingController(text: '${u['nom'] ?? ''}');
    final prenom = TextEditingController(text: '${u['prenom'] ?? ''}');
    final username = TextEditingController(text: '${u['username'] ?? ''}');
    final tel = TextEditingController(text: '${u['telephone'] ?? ''}');

    final valide = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Modifier mon profil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nom,
                  decoration: const InputDecoration(labelText: 'Nom')),
              TextField(
                  controller: prenom,
                  decoration: const InputDecoration(labelText: 'Prénom')),
              TextField(
                  controller: username,
                  decoration:
                      const InputDecoration(labelText: "Nom d'utilisateur")),
              TextField(
                  controller: tel,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Téléphone')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Enregistrer')),
        ],
      ),
    );

    if (valide != true || !mounted) return;

    try {
      final r = await ApiClient.put('/profile/${u['id']}', {
        'nom': nom.text,
        'prenom': prenom.text,
        'username': username.text,
        'telephone': tel.text,
      });
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        final d = ApiClient.decode(r);
        setState(() {
          Session.user = {
            ...u,
            'nom': d['nom'],
            'prenom': d['prenom'],
            'username': d['username'],
            'telephone': d['telephone'],
          };
        });
        toast(context, 'Profil modifié avec succès');
      } else {
        toast(context, ApiClient.erreur(r));
      }
    } catch (_) {
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
  }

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
        if (Session.role == 'CLIENT') ...[
          FilledButton.icon(
            onPressed: _modifier,
            icon: const Icon(Icons.edit),
            label: const Text('Modifier mon profil'),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: () => deconnecter(context),
          icon: const Icon(Icons.logout),
          label: const Text('Se déconnecter'),
        ),
      ],
    );
  }
}
