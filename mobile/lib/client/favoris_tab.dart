// Fichier : client/favoris_tab.dart
// US15 : favoris du client sur mobile (afficher, retirer, ajouter au panier, voir le détail).
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Panier
import '../cart.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';
// Importe un autre fichier
import 'pizza_details_page.dart';

// Couleur dorée
const _or = Color(0xFFF5C9A3);
// Rouge du site
const _rougeWeb = Color(0xFFB01E30);

// Widget avec état (son affichage change)
class FavorisTab extends StatefulWidget {
  // Constructeur constant
  const FavorisTab({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<FavorisTab> createState() => _FavorisTabState();
}

// Objet qui garde l'état de la page
class _FavorisTabState extends State<FavorisTab> {
  // Liste des pizzas favorites
  List<dynamic> _favoris = [];
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Charge les favoris dès l'ouverture
    _charger();
  }

  // Charge les favoris
  Future<void> _charger() async {
    // Met à jour l'affichage :
    setState(() {
      // chargement en cours
      _chargement = true;
      // pas d'erreur
      _erreur = null;
    });
    // try : gestion des erreurs
    try {
      // GET /api/favoris
      final r = await ApiClient.get('/favoris');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde la liste
        _favoris = ApiClient.decode(r) as List;
      // Sinon...
      } else {
        // ... message d'erreur du serveur
        _erreur = ApiClient.erreur(r);
      }
    // Serveur injoignable...
    } catch (e) {
      // ... message
      _erreur = 'Impossible de contacter le serveur';
    }
    // Fin du chargement
    if (mounted) setState(() => _chargement = false);
  }

  // Retire un favori
  Future<void> _retirer(int id) async {
    // DELETE /api/favoris/{id}
    final r = await ApiClient.delete('/favoris/$id');
    // Page fermée : on arrête
    if (!mounted) return;
    // Réussite...
    if (ApiClient.ok(r)) {
      // ... retire la pizza de la liste affichée
      setState(() => _favoris.removeWhere((p) => p['id'] == id));
    // Sinon...
    } else {
      // ... message d'erreur
      toast(context, ApiClient.erreur(r));
    }
  }

  // Ajout rapide : première taille, première pâte, sans garniture.
  // Ajoute une pizza favorite au panier
  Future<void> _ajouter(dynamic p) async {
    // GET /api/tailles
    final r = await ApiClient.get('/tailles');
    // Page fermée : on arrête
    if (!mounted) return;
    // Liste des tailles (vide en cas d'erreur)
    final tailles = ApiClient.ok(r) ? ApiClient.decode(r) as List : [];
    // Aucune taille...
    if (tailles.isEmpty) {
      // ... message...
      toast(context, 'Impossible de charger les options');
      // ... arrêt
      return;
    }
    // Première taille de la liste
    final taille = tailles.first;
    // Ajoute au panier un article :
    Cart.instance.add(CartItem(
      // identifiant
      id: p['id'] as int,
      // nom
      nom: '${p['nom']}',
      // prix calculé :
      prixUnitaire: calculPrix(
        // prix de base
        base: nombre(p['prix']),
        // supplément de la taille
        supplementTaille: nombre(taille['supplement']),
        // première pâte (Fine)
        pate: pates.first,
        // aucune garniture
        prixGarnitures: 0.0,
      ),
      // taille
      taille: '${taille['nom']}',
      // pâte
      pate: pates.first,
      // garnitures vides
      garnitures: <String>[],
    ));
    // Message de confirmation
    toast(context, 'Pizza ajoutée au panier');
  }

  // Style commun des boutons à contour (couleurs modifiables)
  ButtonStyle _contour(Color bord, Color texte) => OutlinedButton.styleFrom(
        // Couleur du texte et des icônes
        foregroundColor: texte,
        // Bordure
        side: BorderSide(color: bord),
        // Forme
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      );

  // Fabrique la carte d'une pizza favorite
  Widget _carte(dynamic p) {
    // Nom du fichier image
    final fichier = '${p['nom']}'.toLowerCase().replaceAll(' ', '_');

    // Boîte
    return Container(
      // Marge extérieure
      margin: const EdgeInsets.only(bottom: 16),
      // Marge intérieure
      padding: const EdgeInsets.all(16),
      // Décoration
      decoration: BoxDecoration(
        // Couleur
        color: const Color(0xFF3D2224),
        // Coins arrondis
        borderRadius: BorderRadius.circular(14),
        // Bordure
        border: Border.all(color: Colors.white12),
      ),
      // Éléments en colonne
      child: Column(
        // Liste des éléments enfants
        children: [
          // Coupe les coins arrondis
          ClipRRect(
            // Coins arrondis
            borderRadius: BorderRadius.circular(12),
            // Image du dossier assets
            child: Image.asset(
              // Chemin de l'image
              'assets/images/$fichier.jpg',
              // Largeur
              width: 150,
              // Hauteur
              height: 150,
              // Ajustement de l'image
              fit: BoxFit.cover,
              // Si l'image manque...
              errorBuilder: (_, __, ___) =>
                  // ... emoji
                  const Text('🍕', style: TextStyle(fontSize: 80)),
            ),
          ),
          // Espace vertical
          const SizedBox(height: 16),
          // Nom de la pizza
          Text('${p['nom']}',
              // Style
              style: const TextStyle(
                  // Taille du texte
                  fontSize: 22, fontWeight: FontWeight.bold, color: _or)),
          // Espace vertical
          const SizedBox(height: 8),
          // Description
          Text('${p['description'] ?? ''}',
              // Alignement du texte
              textAlign: TextAlign.center,
              // Style
              style: const TextStyle(color: Colors.white70)),
          // Espace vertical
          const SizedBox(height: 8),
          // Prix
          Text(dt(nombre(p['prix'])),
              // Style
              style: const TextStyle(
                  // Taille du texte
                  fontSize: 18,
                  // Épaisseur du texte
                  fontWeight: FontWeight.bold,
                  // Couleur
                  color: Colors.white)),
          // Espace vertical
          const SizedBox(height: 16),
          // Éléments en ligne
          Row(
            // Liste des éléments enfants
            children: [
              // Prend la place restante
              Expanded(
                // Bouton à contour
                child: OutlinedButton(
                  // Style
                  style: _contour(_or, _or),
                  // Ouvre la page de détail...
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      // ... de la pizza...
                      builder: (_) => PizzaDetailsPage(
                          // ... (convertie en Map)
                          pizza: Map<String, dynamic>.from(p)))),
                  // Texte affiché
                  child: const Text('Voir les détails',
                      // Alignement du texte
                      textAlign: TextAlign.center),
                ),
              ),
              // Espace horizontal
              const SizedBox(width: 10),
              // Prend la place restante
              Expanded(
                // Bouton plein
                child: FilledButton(
                  // Bouton plein
                  style: FilledButton.styleFrom(
                    // Couleur de fond
                    backgroundColor: _rougeWeb,
                    // Couleur du texte et des icônes
                    foregroundColor: Colors.white,
                    // Forme
                    shape: RoundedRectangleBorder(
                        // Coins arrondis
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  // Ajoute au panier
                  onPressed: () => _ajouter(p),
                  // Texte affiché
                  child: const Text('Ajouter au panier',
                      // Alignement du texte
                      textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
          // Espace vertical
          const SizedBox(height: 10),
          // Bouton à contour
          OutlinedButton(
            // Style
            style: _contour(_rougeWeb, Colors.white),
            // Retire des favoris
            onPressed: () => _retirer(p['id'] as int),
            // Texte affiché
            child: const Text('♡ Retirer des favoris'),
          ),
        ],
      ),
    );
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Renvoie le résultat
    return Etat(
      chargement: _chargement,
      erreur: _erreur,
      recharger: _charger,
      // Boîte
      child: Container(
        // Décoration
        decoration: const BoxDecoration(
          // Dégradé de couleurs
          gradient: LinearGradient(
            // Début du dégradé
            begin: Alignment.topCenter,
            // Fin du dégradé
            end: Alignment.bottomCenter,
            // Couleurs du dégradé
            colors: [Color(0xFF351314), Color(0xFF220C0D)],
          ),
        ),
        // Tirer vers le bas : recharge la liste
        child: RefreshIndicator(
          // Action d'actualisation
          onRefresh: _charger,
          // Liste défilante
          child: ListView(
            // Comportement du défilement
            physics: const AlwaysScrollableScrollPhysics(),
            // Marge intérieure
            padding: const EdgeInsets.all(16),
            // Liste des éléments enfants
            children: [
              // Titre
              const Text('💗 Mes Favoris',
                  // Alignement du texte
                  textAlign: TextAlign.center,
                  // Style
                  style: TextStyle(
                      // Taille du texte
                      fontSize: 28,
                      // Épaisseur du texte
                      fontWeight: FontWeight.bold,
                      // Couleur
                      color: _or)),
              // Espace vertical
              const SizedBox(height: 20),
              // Aucun favori...
              if (_favoris.isEmpty)
                // ... message
                const Text("Vous n'avez pas encore de favoris",
                    // Alignement du texte
                    textAlign: TextAlign.center,
                    // Style
                    style: TextStyle(color: Colors.white)),
              // Une carte pour chaque favori
              for (final p in _favoris) _carte(p),
            ],
          ),
        ),
      ),
    );
  }
}