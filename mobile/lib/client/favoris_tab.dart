import 'package:flutter/material.dart';
import '../api_client.dart';
import '../common.dart';
import 'pizza_details_page.dart';

class FavorisTab extends StatefulWidget {
  const FavorisTab({super.key});

  @override
  State<FavorisTab> createState() => _FavorisTabState();
}

class _FavorisTabState extends State<FavorisTab> {
  List<dynamic> _favoris = [];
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
      final r = await ApiClient.get('/favoris');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _favoris = ApiClient.decode(r) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  Future<void> _retirer(int id) async {
    final r = await ApiClient.delete('/favoris/$id');
    if (!mounted) return;
    if (ApiClient.ok(r)) {
      setState(() => _favoris.removeWhere((p) => p['id'] == id));
    } else {
      toast(context, ApiClient.erreur(r));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Etat(
      chargement: _chargement,
      erreur: _erreur,
      recharger: _charger,
      child: _favoris.isEmpty
          ? const Center(child: Text("Vous n'avez pas encore de favoris"))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final p in _favoris)
                  Card(
                    child: ListTile(
                      leading: const Text('🍕', style: TextStyle(fontSize: 28)),
                      title: Text('${p['nom']}'),
                      subtitle: Text(
                          '${p['description'] ?? ''}\n${dt(nombre(p['prix']))}'),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.favorite, color: rouge),
                        onPressed: () => _retirer(p['id'] as int),
                      ),
                      // Recommander depuis les favoris : ouvre la personnalisation
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => PizzaDetailsPage(
                              pizza: Map<String, dynamic>.from(p)))),
                    ),
                  ),
              ],
            ),
    );
  }
}
