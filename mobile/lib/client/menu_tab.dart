import 'dart:math';
import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';
import 'pizza_details_page.dart';

// ---------------- Couleurs (version web) ----------------
class PizzaColors {
  static const barre = Color(0xFF2B050B);
  static const fondHaut = Color(0xFF5C0B1A);
  static const fondBas = Color(0xFF240308);
  static const carte = Color(0xE62B050B);
  static const bordure = Color(0x40F5D58A);
  static const or = Color(0xFFF5D58A);
  static const orBouton = Color(0xFFD4A84B);
  static const rouge = Color(0xFFB01030);
}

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
    if (connexionRequise(context)) return;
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

  // Ajout rapide : première taille, première pâte, sans garniture.
  Future<void> _ajouterRapide(dynamic p) async {
    if (connexionRequise(context)) return;
    final rt = await ApiClient.get('/tailles');
    if (!mounted) return;
    final tailles = ApiClient.ok(rt) ? ApiClient.decode(rt) as List : [];
    if (tailles.isEmpty) {
      toast(context, 'Impossible de charger les options');
      return;
    }
    final taille = tailles.first;
    final pate = pates.first;
    Cart.instance.add(CartItem(
      id: p['id'] as int,
      nom: '${p['nom']}',
      prixUnitaire: calculPrix(
        base: nombre(p['prix']),
        supplementTaille: nombre(taille['supplement']),
        pate: pate,
        prixGarnitures: 0.0,
      ),
      taille: '${taille['nom']}',
      pate: pate,
      garnitures: <String>[],
    ));
    toast(context, 'Pizza ajoutée au panier (${taille['nom']}, $pate)');
  }

  Widget _carte(dynamic p) {
    final favori = _favoris.contains(p['id']);
    final fichier = '${p['nom']}'.toLowerCase().replaceAll(' ', '_');
    final forme =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    const emoji = Center(child: Text('🍕', style: TextStyle(fontSize: 64)));
    const titre = TextStyle(
        fontSize: 20, fontWeight: FontWeight.bold, color: PizzaColors.or);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PizzaColors.carte,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PizzaColors.bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 3 / 2,
              child: Image.asset(
                'assets/images/$fichier.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => emoji,
              ),
            ),
          ),
          IconButton(
            onPressed: () => _basculerFavori(p['id'] as int),
            icon: Icon(
              favori ? Icons.favorite : Icons.favorite_border,
              color: favori ? const Color(0xFFD00A35) : Colors.white,
              size: 30,
            ),
          ),
          Text('${p['nom']}', textAlign: TextAlign.center, style: titre),
          Text(
            '${p['description'] ?? ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(dt(nombre(p['prix'])),
              textAlign: TextAlign.center, style: titre),
          const SizedBox(height: 8),
          Center(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PizzaDetailsPage(pizza: p))),
              style: OutlinedButton.styleFrom(
                foregroundColor: PizzaColors.or,
                side: const BorderSide(color: PizzaColors.bordure),
                shape: forme,
              ),
              child: const Text('Voir les détails'),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => _ajouterRapide(p),
            style: FilledButton.styleFrom(
              backgroundColor: PizzaColors.rouge,
              foregroundColor: Colors.white,
              shape: forme,
            ),
            child: const Text('Ajouter au panier'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Etat(
      chargement: _chargement,
      erreur: _erreur,
      recharger: _charger,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [PizzaColors.fondHaut, PizzaColors.fondBas],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _charger,
          child: LayoutBuilder(
            builder: (context, box) {
              // 1 colonne sur téléphone, 2 sur écran large.
              final largeur = (box.maxWidth - 32).clamp(0.0, 800.0);
              final colonnes = largeur >= 560 ? 2 : 1;
              final largeurCarte =
                  (largeur - (colonnes - 1) * 16) / colonnes;

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: SizedBox(
                    width: largeur,
                    child: Column(
                      children: [
                        const Text(
                          'Nos Pizzas',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: PizzaColors.or,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => afficherSurprise(context, _pizzas),
                          style: FilledButton.styleFrom(
                            backgroundColor: PizzaColors.orBouton,
                            foregroundColor: PizzaColors.barre,
                          ),
                          child: const Text('🎲 Surprise Me'),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            for (final p in _pizzas)
                              SizedBox(width: largeurCarte, child: _carte(p)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ---------------- Surprise Me ----------------

Future<void> afficherSurprise(
    BuildContext context, List<dynamic> pizzas) async {
  if (pizzas.isEmpty) return;

  // Vérifier si le client est connecté
  if (Session.user == null) {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Connexion requise'),
        content: const Text(
          'Vous devez être connecté pour utiliser Surprise Me.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, '/signup');
            },
            child: const Text('Créer un compte'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamed(context, '/login');
            },
            child: const Text("J'ai déjà un compte"),
          ),
        ],
      ),
    );
    return;
  }

  // Charger les tailles et les garnitures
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
      choisies.add(
        restantes.removeAt(hasard.nextInt(restantes.length)),
      );
    }

    final prix = calculPrix(
      base: nombre(pizza['prix']),
      supplementTaille: nombre(taille['supplement']),
      pate: pate,
      prixGarnitures: choisies.fold(
        0.0,
        (s, g) => s + nombre(g['prix']),
      ),
    );

    return CartItem(
      id: pizza['id'] as int,
      nom: '${pizza['nom']}',
      prixUnitaire: prix,
      taille: '${taille['nom']}',
      pate: pate,
      garnitures: [
        for (final g in choisies) '${g['nom']}'
      ],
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
            Text(
              dt(courante.prixUnitaire),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: rouge,
              ),
            ),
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
