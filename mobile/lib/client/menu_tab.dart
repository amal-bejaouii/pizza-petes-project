import 'dart:math';
import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';
import 'pizza_details_page.dart';

class MenuTab extends StatefulWidget {
  const MenuTab({super.key});

  @override
  State<MenuTab> createState() => _MenuTabState();
}

class _MenuTabState extends State<MenuTab> {
  List<dynamic> _pizzas = [];
  final Set<int> _favoris = {};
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
      final f = await ApiClient.get('/favoris');
      if (!mounted) return;
      if (!ApiClient.ok(r)) {
        setState(() => _erreur = ApiClient.erreur(r));
      } else {
        _pizzas = ApiClient.decode(r) as List;
        _favoris.clear();
        if (ApiClient.ok(f)) {
          for (final p in ApiClient.decode(f) as List) {
            _favoris.add(p['id'] as int);
          }
        }
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  Future<void> _basculerFavori(int id) async {
    final estFavori = _favoris.contains(id);
    final r = estFavori
        ? await ApiClient.delete('/favoris/$id')
        : await ApiClient.post('/favoris/$id');
    if (!mounted) return;
    if (ApiClient.ok(r)) {
      setState(() => estFavori ? _favoris.remove(id) : _favoris.add(id));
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
      child: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              color: Colors.amber.shade100,
              child: ListTile(
                leading: const Text('🎲', style: TextStyle(fontSize: 28)),
                title: const Text('Surprise Me'),
                subtitle: const Text('Une pizza aléatoire rien que pour vous'),
                onTap: () => afficherSurprise(context, _pizzas),
              ),
            ),
            for (final p in _pizzas)
              Card(
                child: ListTile(
                  leading: const Text('🍕', style: TextStyle(fontSize: 30)),
                  title: Text('${p['nom']}'),
                  subtitle: Text('${p['description'] ?? ''}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(dt(nombre(p['prix'])),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: Icon(
                          _favoris.contains(p['id'])
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: rouge,
                        ),
                        onPressed: () => _basculerFavori(p['id'] as int),
                      ),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PizzaDetailsPage(pizza: p))),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Surprise Me ----------------
Future<void> afficherSurprise(BuildContext context, List<dynamic> pizzas) async {
  if (pizzas.isEmpty) return;

  final rt = await ApiClient.get('/tailles');
  final rg = await ApiClient.get('/garnitures');
  if (!context.mounted) return;
  if (!ApiClient.ok(rt) || !ApiClient.ok(rg)) {
    toast(context, 'Impossible de charger les options');
    return;
  }

  final tailles = ApiClient.decode(rt) as List;
  final garnitures = ApiClient.decode(rg) as List;
  if (tailles.isEmpty) return;

  final hasard = Random();

  CartItem tirer() {
    final pizza = pizzas[hasard.nextInt(pizzas.length)];
    final taille = tailles[hasard.nextInt(tailles.length)];
    final pate = pates[hasard.nextInt(pates.length)];

    final restantes = List<dynamic>.from(garnitures);
    final choisies = <dynamic>[];
    final nombreG = min(1 + hasard.nextInt(2), restantes.length);
    for (var i = 0; i < nombreG; i++) {
      choisies.add(restantes.removeAt(hasard.nextInt(restantes.length)));
    }

    final prix = calculPrix(
      base: nombre(pizza['prix']),
      supplementTaille: nombre(taille['supplement']),
      pate: pate,
      prixGarnitures: choisies.fold(0.0, (s, g) => s + nombre(g['prix'])),
    );

    return CartItem(
      id: pizza['id'] as int,
      nom: '${pizza['nom']}',
      prixUnitaire: prix,
      taille: '${taille['nom']}',
      pate: pate,
      garnitures: [for (final g in choisies) '${g['nom']}'],
    );
  }

  var courante = tirer();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text('🎲 ${courante.nom}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Taille : ${courante.taille}'),
            Text('Pâte : ${courante.pate}'),
            Text('Garnitures : ${courante.garnitures.join(', ')}'),
            const SizedBox(height: 8),
            Text(dt(courante.prixUnitaire),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18, color: rouge)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => setLocal(() => courante = tirer()),
            child: const Text('Relancer'),
          ),
          FilledButton(
            onPressed: () {
              Cart.instance.add(courante);
              Navigator.of(ctx).pop();
              toast(context, 'Pizza ajoutée au panier');
            },
            child: const Text('Ajouter au panier'),
          ),
        ],
      ),
    ),
  );
}
