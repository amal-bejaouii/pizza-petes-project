// Fichier : client/menu_tab.dart
// Menu mobile : liste des pizzas, favoris (US15), ajout rapide au panier (US10) et « Surprise Me » (US18).
// Random, min : tirage au hasard
import 'dart:math';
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

// ---------------- Couleurs (version web) ----------------
// Couleurs reprises du site web :
class PizzaColors {
  // barre
  static const barre = Color(0xFF2B050B);
  // haut du fond
  static const fondHaut = Color(0xFF5C0B1A);
  // bas du fond
  static const fondBas = Color(0xFF240308);
  // fond des cartes
  static const carte = Color(0xE62B050B);
  // bordure des cartes
  static const bordure = Color(0x40F5D58A);
  // doré
  static const or = Color(0xFFF5D58A);
  // bouton doré
  static const orBouton = Color(0xFFD4A84B);
  // rouge
  static const rouge = Color(0xFFB01030);
}

// Widget avec état (son affichage change)
class MenuTab extends StatefulWidget {
  // Constructeur constant
  const MenuTab({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<MenuTab> createState() => _MenuTabState();
}

// Objet qui garde l'état de la page
class _MenuTabState extends State<MenuTab> {
  // Liste des pizzas reçues
  List<dynamic> _pizzas = [];
  // Identifiants des pizzas favorites
  final Set<int> _favoris = {};
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;
  
  // Texte tapé dans la recherche
  String _recherche = '';

  // Ignore les majuscules et les accents
  String _normaliser(String texte) => texte
      .toLowerCase()
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[àâ]'), 'a')
      .replaceAll(RegExp('[îï]'), 'i');

  // Pizzas dont le nom ou la description contient le texte cherché
  List<dynamic> get _pizzasFiltrees => _pizzas
      .where((p) => _normaliser('${p['nom']} ${p['description'] ?? ''}')
          .contains(_normaliser(_recherche.trim())))
      .toList();

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Charge les données dès l'ouverture
    _charger();
  }

  // Charge les pizzas et les favoris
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
      // GET /api/pizzas
      final r = await ApiClient.get('/pizzas');
      // GET /api/favoris (refusé si personne n'est connecté)
      final f = await ApiClient.get('/favoris');
      // Page fermée : on arrête
      if (!mounted) return;
      // Erreur sur les pizzas...
      if (!ApiClient.ok(r)) {
        // ... on affiche le message
        setState(() => _erreur = ApiClient.erreur(r));
      // Sinon...
      } else {
        // ... on garde la liste des pizzas
        _pizzas = ApiClient.decode(r) as List;
        // on vide les favoris
        _favoris.clear();
        // si les favoris sont reçus...
        if (ApiClient.ok(f)) {
          // ... pour chaque favori...
          for (final p in ApiClient.decode(f) as List) {
            // ... on garde l'identifiant
            _favoris.add(p['id'] as int);
          }
        }
      }
    // Serveur injoignable...
    } catch (e) {
      // ... message
      _erreur = 'Impossible de contacter le serveur';
    }
    // Fin du chargement (si la page est encore ouverte)
    if (mounted) setState(() => _chargement = false);
  }

  // Ajoute ou retire un favori
  Future<void> _basculerFavori(int id) async {
    // Visiteur sans compte : on arrête (connexionRequise ouvre la connexion)
    if (connexionRequise(context)) return;
    // Vrai si la pizza est déjà favorite
    final estFavori = _favoris.contains(id);
    // Requête :
    final r = estFavori
        // DELETE pour retirer...
        ? await ApiClient.delete('/favoris/$id')
        // ... POST pour ajouter
        : await ApiClient.post('/favoris/$id');
    // Page fermée : on arrête
    if (!mounted) return;
    // Réussite...
    if (ApiClient.ok(r)) {
      // ... on met à jour l'ensemble des favoris
      setState(() => estFavori ? _favoris.remove(id) : _favoris.add(id));
    // Sinon...
    } else {
      // ... message d'erreur
      toast(context, ApiClient.erreur(r));
    }
  }

  // Ajout rapide : première taille, première pâte, sans garniture.
  // Ajout rapide au panier (taille et pâte par défaut)
  Future<void> _ajouterRapide(dynamic p) async {
    // Visiteur sans compte : on arrête
    if (connexionRequise(context)) return;
    // GET /api/tailles
    final rt = await ApiClient.get('/tailles');
    // Page fermée : on arrête
    if (!mounted) return;
    // Liste des tailles (vide en cas d'erreur)
    final tailles = ApiClient.ok(rt) ? ApiClient.decode(rt) as List : [];
    // Aucune taille...
    if (tailles.isEmpty) {
      // ... message...
      toast(context, 'Impossible de charger les options');
      // ... et arrêt
      return;
    }
    // Première taille de la liste
    final taille = tailles.first;
    // Première pâte (Fine)
    final pate = pates.first;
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
        // pâte
        pate: pate,
        // aucune garniture
        prixGarnitures: 0.0,
      ),
      // taille
      taille: '${taille['nom']}',
      // pâte
      pate: pate,
      // garnitures vides
      garnitures: <String>[],
    ));
    // Affiche un message en bas de l'écran
    toast(context, 'Pizza ajoutée au panier (${taille['nom']}, $pate)');
  // Message de confirmation
  }

  // Fabrique la carte d'une pizza
  Widget _carte(dynamic p) {
    // Vrai si elle est favorite
    final favori = _favoris.contains(p['id']);
    // Nom du fichier image : « 4 Fromages » donne 4_fromages
    final fichier = '${p['nom']}'.toLowerCase().replaceAll(' ', '_');
    // Forme de la carte...
    final forme =
        // Rectangle aux coins arrondis
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    // Emoji affiché si l'image manque
    const emoji = Center(child: Text('🍕', style: TextStyle(fontSize: 64)));
    // Style des titres des cartes
    const titre = TextStyle(
        // Taille du texte
        fontSize: 20, fontWeight: FontWeight.bold, color: PizzaColors.or);

    // Carte
    return Container(
      // Marge intérieure
      padding: const EdgeInsets.all(12),
      // Décoration
      decoration: BoxDecoration(
        // Couleur
        color: PizzaColors.carte,
        // Coins arrondis
        borderRadius: BorderRadius.circular(14),
        // Bordure
        border: Border.all(color: PizzaColors.bordure),
      ),
      // Éléments en colonne
      child: Column(
        // Alignement perpendiculaire des éléments
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // Liste des éléments enfants
        children: [
          // Coupe les coins arrondis
          ClipRRect(
            // Coins arrondis
            borderRadius: BorderRadius.circular(10),
            // Contenu
            child: AspectRatio(
              // Format de l'image 3/2
              aspectRatio: 3 / 2,
              // Image du dossier assets
              child: Image.asset(
                // Chemin de l'image
                'assets/images/$fichier.jpg',
                // Ajustement de l'image
                fit: BoxFit.cover,
                // Si l'image manque : emoji
                errorBuilder: (_, __, ___) => emoji,
              ),
            ),
          ),
          // Bouton icône
          IconButton(
            // Clic sur le cœur
            onPressed: () => _basculerFavori(p['id'] as int),
            // Icône
            icon: Icon(
              // Cœur plein si favori, vide sinon
              favori ? Icons.favorite : Icons.favorite_border,
              // Couleur
              color: favori ? const Color(0xFFD00A35) : Colors.white,
              // Taille
              size: 30,
            ),
          ),
          // Nom de la pizza
          Text('${p['nom']}', textAlign: TextAlign.center, style: titre),
          // Texte affiché
          Text(
            // Description
            '${p['description'] ?? ''}',
            // Alignement du texte
            textAlign: TextAlign.center,
            // Style
            style: const TextStyle(color: Colors.white),
          ),
          // Espace vertical
          const SizedBox(height: 12),
          // Prix
          Text(dt(nombre(p['prix'])),
              // Alignement du texte
              textAlign: TextAlign.center, style: titre),
          // Espace vertical
          const SizedBox(height: 8),
          // Centre le contenu
          Center(
            // Bouton à contour
            child: OutlinedButton(
              // Ouvre la page de détail et personnalisation de cette pizza
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  // ... (US03, US08)
                  builder: (_) => PizzaDetailsPage(pizza: p))),
              // Bouton à contour
              style: OutlinedButton.styleFrom(
                // Couleur du texte et des icônes
                foregroundColor: PizzaColors.or,
                // Bordure
                side: const BorderSide(color: PizzaColors.bordure),
                // Forme
                shape: forme,
              ),
              // Texte affiché
              child: const Text('Voir les détails'),
            ),
          ),
          // Espace vertical
          const SizedBox(height: 10),
          // Bouton Ajouter au panier
          FilledButton(
            // Ajout rapide
            onPressed: () => _ajouterRapide(p),
            // Bouton plein
            style: FilledButton.styleFrom(
              // Couleur de fond
              backgroundColor: PizzaColors.rouge,
              // Couleur du texte et des icônes
              foregroundColor: Colors.white,
              // Forme
              shape: forme,
            ),
            // Texte affiché
            child: const Text('Ajouter au panier'),
          ),
        ],
      ),
    );
  }

  // Redéfinit build
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Widget commun : chargement, erreur ou contenu
    return Etat(
      // vrai pendant le chargement
      chargement: _chargement,
      // message d'erreur
      erreur: _erreur,
      // fonction Réessayer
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
            colors: [PizzaColors.fondHaut, PizzaColors.fondBas],
          ),
        ),
        // Tirer vers le bas : recharge le menu
        child: RefreshIndicator(
          // Action d'actualisation
          onRefresh: _charger,
          // Calcule la largeur disponible
          child: LayoutBuilder(
            // Construit le contenu
            builder: (context, box) {
              // 1 colonne sur téléphone, 2 sur écran large.
              // Largeur utile (32 pixels de marge, 800 maximum)
              final largeur = (box.maxWidth - 32).clamp(0.0, 800.0);
              // 2 colonnes si l'écran est large, sinon 1
              final colonnes = largeur >= 560 ? 2 : 1;
              // Largeur d'une carte...
              final largeurCarte =
                  // ... selon le nombre de colonnes
                  (largeur - (colonnes - 1) * 16) / colonnes;

              // Contenu défilant
              return SingleChildScrollView(
                // Comportement du défilement
                physics: const AlwaysScrollableScrollPhysics(),
                // Marge intérieure
                padding: const EdgeInsets.all(16),
                // Centre le contenu
                child: Center(
                  // Boîte de taille fixe
                  child: SizedBox(
                    // Largeur
                    width: largeur,
                    // Éléments en colonne
                    child: Column(
                      // Liste des éléments enfants
                      children: [
                        // Texte affiché
                        const Text(
                          // Titre de la page
                          'Nos Pizzas',
                          // Style
                          style: TextStyle(
                            // Police
                            fontFamily: 'serif',
                            // Taille du texte
                            fontSize: 30,
                            // Épaisseur du texte
                            fontWeight: FontWeight.bold,
                            // Couleur
                            color: PizzaColors.or,
                          ),
                        ),
                        // Espace vertical
                        const SizedBox(height: 12),
                        // Bouton plein
                        FilledButton(
                          // Bouton Surprise Me
                          onPressed: () => afficherSurprise(context, _pizzas),
                          // Bouton plein
                          style: FilledButton.styleFrom(
                            // Couleur de fond
                            backgroundColor: PizzaColors.orBouton,
                            // Couleur du texte et des icônes
                            foregroundColor: PizzaColors.barre,
                          ),
                          // Texte affiché
                          child: const Text('🎲 Surprise Me'),
                        ),
                        // Espace vertical
                        const SizedBox(height: 20),
                                                TextField(
                          onChanged: (texte) => setState(() => _recherche = texte),
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Rechercher une pizza...',
                            hintStyle: TextStyle(color: Colors.white70),
                            prefixIcon: Icon(Icons.search, color: PizzaColors.or),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_pizzasFiltrees.isEmpty)
                          const Text('Aucune pizza trouvée.',
                              style: TextStyle(color: Colors.white)),
                        // Éléments qui passent à la ligne si besoin
                        Wrap(
                          // Espace entre les éléments
                          spacing: 16,
                          // Espace entre les lignes
                          runSpacing: 16,
                          // Liste des éléments enfants
                          children: [
                            // Une carte pour chaque pizza
                                                      for (final p in _pizzasFiltrees)
                              // ... de la largeur calculée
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
// US18 : affiche une pizza surprise dans une fenêtre
Future<void> afficherSurprise(
    // Contexte et liste des pizzas
    BuildContext context, List<dynamic> pizzas) async {
  // Pas de pizza : rien à faire
  if (pizzas.isEmpty) return;

  // GET /api/tailles
  final rt = await ApiClient.get('/tailles');
  // GET /api/garnitures
  final rg = await ApiClient.get('/garnitures');
  // Page fermée : on arrête
  if (!context.mounted) return;
  // Si une des deux requêtes échoue...
  if (!ApiClient.ok(rt) || !ApiClient.ok(rg)) {
    // ... message...
    toast(context, 'Impossible de charger les options');
    // ... et arrêt
    return;
  }

  // Liste des tailles
  final tailles = ApiClient.decode(rt) as List;
  // Liste des garnitures
  final garnitures = ApiClient.decode(rg) as List;
  // Aucune taille : on arrête
  if (tailles.isEmpty) return;

  // Générateur de nombres au hasard
  final hasard = Random();

  // Fabrique une pizza surprise
  CartItem tirer() {
    // pizza au hasard
    final pizza = pizzas[hasard.nextInt(pizzas.length)];
    // taille au hasard
    final taille = tailles[hasard.nextInt(tailles.length)];
    // pâte au hasard
    final pate = pates[hasard.nextInt(pates.length)];

    // copie des garnitures
    final restantes = List<dynamic>.from(garnitures);
    // garnitures tirées
    final choisies = <dynamic>[];
    // 1 ou 2 garnitures, sans dépasser le nombre disponible
    final nombreG = min(1 + hasard.nextInt(2), restantes.length);
    // répète nombreG fois :
    for (var i = 0; i < nombreG; i++) {
      // retire une garniture au hasard et l'ajoute (pas de doublon)
      choisies.add(restantes.removeAt(hasard.nextInt(restantes.length)));
    }

    // prix de la surprise :
    final prix = calculPrix(
      // prix de base
      base: nombre(pizza['prix']),
      // supplément de la taille
      supplementTaille: nombre(taille['supplement']),
      // pâte
      pate: pate,
      // somme des prix des garnitures
      prixGarnitures: choisies.fold(0.0, (s, g) => s + nombre(g['prix'])),
    );

    // renvoie l'article :
    return CartItem(
      // identifiant
      id: pizza['id'] as int,
      // nom
      nom: '${pizza['nom']}',
      // prix
      prixUnitaire: prix,
      // taille
      taille: '${taille['nom']}',
      // pâte
      pate: pate,
      // noms des garnitures
      garnitures: [for (final g in choisies) '${g['nom']}'],
    );
  }

  // Première surprise
  var courante = tirer();

  // Ouvre la fenêtre
  await showDialog<void>(
    // contexte
    context: context,
    // StatefulBuilder : la fenêtre peut se redessiner seule
    builder: (ctx) => StatefulBuilder(
      // fenêtre de dialogue
      builder: (ctx, setLocal) => AlertDialog(
        // Titre
        title: Text('🎲 ${courante.nom}'),
        // Éléments en colonne
        content: Column(
          // Taille sur l'axe principal
          mainAxisSize: MainAxisSize.min,
          // Alignement perpendiculaire des éléments
          crossAxisAlignment: CrossAxisAlignment.start,
          // Liste des éléments enfants
          children: [
            // Texte affiché
            Text('Taille : ${courante.taille}'),
            // Texte affiché
            Text('Pâte : ${courante.pate}'),
            // Texte affiché
            Text('Garnitures : ${courante.garnitures.join(', ')}'),
            // Espace vertical
            const SizedBox(height: 8),
            // Texte affiché
            Text(dt(courante.prixUnitaire),
                // Style
                style: const TextStyle(
                    // Épaisseur du texte
                    fontWeight: FontWeight.bold, fontSize: 18, color: rouge)),
          ],
        ),
        // Boutons à droite de la barre
        actions: [
          // Bouton texte
          TextButton(
            // Bouton « Une autre » : tire une nouvelle surprise
            onPressed: () => setLocal(() => courante = tirer()),
            // Texte affiché
            child: const Text('Relancer'),
          ),
          // Bouton plein
          FilledButton(
            // Bouton Ajouter au panier :
            onPressed: () {
              // ajoute la surprise
              Cart.instance.add(courante);
              // ferme la fenêtre
              Navigator.of(ctx).pop();
              // Affiche un message en bas de l'écran
              toast(context, 'Pizza ajoutée au panier');
            },
            // Texte affiché
            child: const Text('Ajouter au panier'),
          ),
        ],
      ),
    ),
  );
}