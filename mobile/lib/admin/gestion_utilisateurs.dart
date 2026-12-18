import 'package:flutter/material.dart';
import '../api_client.dart';
import '../common.dart';

class GestionUtilisateurs extends StatefulWidget {
  const GestionUtilisateurs({super.key});

  @override
  State<GestionUtilisateurs> createState() => _GestionUtilisateursState();
}

class _GestionUtilisateursState extends State<GestionUtilisateurs> {
  List<dynamic> _users = [];
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final r = await ApiClient.get('/admin/utilisateurs');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _users = ApiClient.decode(r) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  Future<void> _modifier(Map u) async {
    final nom = TextEditingController(text: '${u['nom']}');
    final prenom = TextEditingController(text: '${u['prenom']}');
    final username = TextEditingController(text: '${u['username']}');
    final tel = TextEditingController(text: '${u['telephone']}');
    var role = '${u['role']}';

    final valide = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Modifier le compte'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom')),
                TextField(controller: prenom, decoration: const InputDecoration(labelText: 'Prénom')),
                TextField(controller: username, decoration: const InputDecoration(labelText: "Nom d'utilisateur")),
                TextField(controller: tel, decoration: const InputDecoration(labelText: 'Téléphone')),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: role,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'CLIENT', child: Text('Client')),
                    DropdownMenuItem(value: 'LIVREUR', child: Text('Livreur')),
                  ],
                  onChanged: (v) => setLocal(() => role = v ?? role),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );

    if (valide != true) return;

    final r = await ApiClient.put('/admin/utilisateurs/${u['id']}', {
      'nom': nom.text,
      'prenom': prenom.text,
      'username': username.text,
      'telephone': tel.text,
      'role': role,
    });
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Compte modifié' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  Future<void> _supprimer(Map u) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ce compte ?'),
        content: Text('${u['prenom']} ${u['nom']}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (oui != true) return;

    final r = await ApiClient.delete('/admin/utilisateurs/${u['id']}');
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Compte supprimé' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des comptes')),
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final u in _users)
              Card(
                child: ListTile(
                  leading: Icon(u['role'] == 'LIVREUR' ? Icons.delivery_dining : Icons.person),
                  title: Text('${u['prenom']} ${u['nom']}'),
                  subtitle: Text('${u['role']} · ${u['telephone']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _modifier(u)),
                      IconButton(icon: const Icon(Icons.delete, color: rouge), onPressed: () => _supprimer(u)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
