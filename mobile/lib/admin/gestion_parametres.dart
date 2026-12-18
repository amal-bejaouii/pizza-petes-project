import 'package:flutter/material.dart';
import '../api_client.dart';
import '../common.dart';

class GestionParametres extends StatefulWidget {
  const GestionParametres({super.key});

  @override
  State<GestionParametres> createState() => _GestionParametresState();
}

class _GestionParametresState extends State<GestionParametres> {
  // garnitures : champ "prix" ; tailles : champ "supplement"
  String _type = 'garnitures';
  List<dynamic> _lignes = [];
  bool _chargement = true;
  String? _erreur;

  String get _champ => _type == 'garnitures' ? 'prix' : 'supplement';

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
      final r = await ApiClient.get('/$_type');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _lignes = ApiClient.decode(r) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  Future<void> _formulaire([Map? ligne]) async {
    final nom = TextEditingController(text: ligne == null ? '' : '${ligne['nom']}');
    final valeur = TextEditingController(text: ligne == null ? '' : '${nombre(ligne[_champ])}');
    final libelle = _type == 'garnitures' ? 'Prix (DT)' : 'Supplément (DT)';

    final valide = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ligne == null ? 'Ajouter' : 'Modifier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom')),
            TextField(
              controller: valeur,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: InputDecoration(labelText: libelle),
            ),
          ],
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
      _champ: double.tryParse(valeur.text.replaceAll(',', '.')),
    };

    final r = ligne == null
        ? await ApiClient.post('/admin/$_type', corps)
        : await ApiClient.put('/admin/$_type/${ligne['id']}', corps);

    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Enregistré' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  Future<void> _supprimer(Map ligne) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('${ligne['nom']}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (oui != true) return;

    final r = await ApiClient.delete('/admin/$_type/${ligne['id']}');
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Supprimé' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tailles et garnitures')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _formulaire(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'garnitures', label: Text('Garnitures')),
                ButtonSegment(value: 'tailles', label: Text('Tailles')),
              ],
              selected: {_type},
              onSelectionChanged: (s) {
                _type = s.first;
                _charger();
              },
            ),
          ),
          Expanded(
            child: Etat(
              chargement: _chargement,
              erreur: _erreur,
              recharger: _charger,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                children: [
                  for (final l in _lignes)
                    Card(
                      child: ListTile(
                        title: Text('${l['nom']}'),
                        subtitle: Text(dt(nombre(l[_champ]))),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit), onPressed: () => _formulaire(l)),
                            IconButton(icon: const Icon(Icons.delete, color: rouge), onPressed: () => _supprimer(l)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
