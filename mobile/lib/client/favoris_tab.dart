import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';
import 'pizza_details_page.dart';

const _or = Color(0xFFF5C9A3);
const _rougeWeb = Color(0xFFB01E30);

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

  // Ajout rapide : première taille, première pâte, sans garniture.
  Future<void> _ajouter(dynamic p) async {
    final r = await ApiClient.get('/tailles');
    if (!mounted) return;
    final tailles = ApiClient.ok(r) ? ApiClient.decode(r) as List : [];
    if (tailles.isEmpty) {
      toast(context, 'Impossible de charger les options');
      return;
    }
    final taille = tailles.first;
    Cart.instance.add(CartItem(
      id: p['id'] as int,
      nom: '${p['nom']}',
      prixUnitaire: calculPrix(
        base: nombre(p['prix']),
        supplementTaille: nombre(taille['supplement']),
        pate: pates.first,
        prixGarnitures: 0.0,
      ),
      taille: '${taille['nom']}',
      pate: pates.first,
      garnitures: <String>[],
    ));
    toast(context, 'Pizza ajoutée au panier');
  }

  ButtonStyle _contour(Color bord, Color texte) => OutlinedButton.styleFrom(
        foregroundColor: texte,
        side: BorderSide(color: bord),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );

  Widget _carte(dynamic p) {
    final fichier = '${p['nom']}'.toLowerCase().replaceAll(' ', '_');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF3D2224),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/$fichier.jpg',
              width: 150,
              height: 150,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Text('🍕', style: TextStyle(fontSize: 80)),
            ),
          ),
          const SizedBox(height: 16),
          Text('${p['nom']}',
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: _or)),
          const SizedBox(height: 8),
          Text('${p['description'] ?? ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(dt(nombre(p['prix'])),
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: _contour(_or, _or),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => PizzaDetailsPage(
                          pizza: Map<String, dynamic>.from(p)))),
                  child: const Text('Voir les détails',
                      textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _rougeWeb,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => _ajouter(p),
                  child: const Text('Ajouter au panier',
                      textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: _contour(_rougeWeb, Colors.white),
            onPressed: () => _retirer(p['id'] as int),
            child: const Text('♡ Retirer des favoris'),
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
            colors: [Color(0xFF351314), Color(0xFF220C0D)],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _charger,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const Text('💗 Mes Favoris',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _or)),
              const SizedBox(height: 20),
              if (_favoris.isEmpty)
                const Text("Vous n'avez pas encore de favoris",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white)),
              for (final p in _favoris) _carte(p),
            ],
          ),
        ),
      ),
    );
  }
}