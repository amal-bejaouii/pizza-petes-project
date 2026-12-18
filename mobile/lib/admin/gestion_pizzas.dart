import 'package:flutter/material.dart';
import '../api_client.dart';
import '../common.dart';

class GestionPizzas extends StatefulWidget {
  const GestionPizzas({super.key});

  @override
  State<GestionPizzas> createState() => _GestionPizzasState();
}

class _GestionPizzasState extends State<GestionPizzas> {
  List<dynamic> _pizzas = [];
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
      final r = await ApiClient.get('/pizzas');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _pizzas = ApiClient.decode(r) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  // pizza == null : ajout
  Future<void> _formulaire([Map? pizza]) async {
    final nom = TextEditingController(text: pizza == null ? '' : '${pizza['nom']}');
    final desc = TextEditingController(text: pizza == null ? '' : '${pizza['description'] ?? ''}');
    final prix = TextEditingController(text: pizza == null ? '' : '${nombre(pizza['prix'])}');

    final valide = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(pizza == null ? 'Ajouter une pizza' : 'Modifier la pizza'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom')),
              TextField(controller: desc, decoration: const InputDecoration(labelText: 'Description')),
              TextField(
                controller: prix,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Prix (DT)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Enregistrer')),
        ],
      ),
    );

    if (valide != true) return;

    final corps = {
      'nom': nom.text.trim(),
      'description': desc.text.trim(),
      'prix': double.tryParse(prix.text.replaceAll(',', '.')),
    };

    final r = pizza == null
        ? await ApiClient.post('/admin/pizzas', corps)
        : await ApiClient.put('/admin/pizzas/${pizza['id']}', corps);

    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Enregistré' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  Future<void> _supprimer(Map p) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette pizza ?'),
        content: Text('${p['nom']}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (oui != true) return;

    final r = await ApiClient.delete('/admin/pizzas/${p['id']}');
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Pizza supprimée' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion des pizzas')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _formulaire(),
        child: const Icon(Icons.add),
      ),
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
          children: [
            for (final p in _pizzas)
              Card(
                child: ListTile(
                  leading: const Text('🍕', style: TextStyle(fontSize: 28)),
                  title: Text('${p['nom']}'),
                  subtitle: Text('${p['description'] ?? ''}\n${dt(nombre(p['prix']))}'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _formulaire(p)),
                      IconButton(icon: const Icon(Icons.delete, color: rouge), onPressed: () => _supprimer(p)),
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
