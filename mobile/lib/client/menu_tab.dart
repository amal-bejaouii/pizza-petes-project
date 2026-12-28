
// Fichier : mobile/lib/client/menu_tab.dart
// Menu mobile : affichage des pizzas, favoris, ajout rapide et Surprise Me.

// Importer les fonctions mathématiques : min().
import 'dart:math';

// Importer la page de connexion.
import '../login_page.dart';

// Importer la page d'inscription.
import '../signup_page.dart';

// Importer les widgets Flutter.
import 'package:flutter/material.dart';

// Importer le client API pour communiquer avec Spring Boot.
import '../api_client.dart';

// Importer les classes du panier.
import '../cart.dart';

// Importer les fonctions et variables communes : Session, toast, etc.
import '../common.dart';

// Importer la page des détails d'une pizza.
import 'pizza_details_page.dart';

// ------------------------------------------------------------
// COULEURS
// ------------------------------------------------------------

// Définir les couleurs utilisées dans le menu.
class PizzaColors {
  // Couleur de la barre supérieure.
  static const barre = Color(0xFF2B050B);

  // Couleur du haut du fond.
  static const fondHaut = Color(0xFF5C0B1A);

  // Couleur du bas du fond.
  static const fondBas = Color(0xFF240308);

  // Couleur de fond des cartes.
  static const carte = Color(0xE62B050B);

  // Couleur de la bordure des cartes.
  static const bordure = Color(0x40F5D58A);

  // Couleur dorée des textes.
  static const or = Color(0xFFF5D58A);

  // Couleur du bouton doré.
  static const orBouton = Color(0xFFD4A84B);

  // Couleur rouge des boutons.
  static const rouge = Color(0xFFB01030);
}

// ------------------------------------------------------------
// VÉRIFICATION DE LA CONNEXION CLIENT
// ------------------------------------------------------------

// Vérifier si un client est connecté.
// Si ce n'est pas le cas, proposer LoginPage ou SignupPage.
Future<bool> _verifierClientEtDemanderConnexion(
  BuildContext context,
) async {
  // Vérifier si une session existe et si son rôle est CLIENT.
  if (Session.user != null && Session.role == 'CLIENT') {
    // Le client est connecté : autoriser l'ajout au panier.
    return true;
  }

  // Afficher une fenêtre demandant une connexion.
  await showDialog<void>(
    // Utiliser le contexte de la page actuelle.
    context: context,

    // Construire la fenêtre.
    builder: (dialogContext) => AlertDialog(
      // Titre de la fenêtre.
      title: const Text('Connexion nécessaire'),

      // Message affiché à l'utilisateur.
      content: const Text(
        'Vous devez être connecté en tant que client '
        'pour ajouter une pizza au panier.',
      ),

      // Boutons disponibles dans la fenêtre.
      actions: [
        // Bouton de connexion.
        TextButton(
          // Action lorsque l'utilisateur clique sur Se connecter.
          onPressed: () {
            // Fermer la fenêtre de demande de connexion.
            Navigator.of(dialogContext).pop();

            // Ouvrir la page LoginPage.
            Navigator.of(context).push(
              MaterialPageRoute(
                // Construire la page de connexion.
                builder: (_) => const LoginPage(),
              ),
            );
          },

          // Texte du bouton.
          child: const Text('Se connecter'),
        ),

        // Bouton d'inscription.
        FilledButton(
          // Action lorsque l'utilisateur clique sur S'inscrire.
          onPressed: () {
            // Fermer la fenêtre de demande de connexion.
            Navigator.of(dialogContext).pop();

            // Ouvrir la page SignupPage.
            Navigator.of(context).push(
              MaterialPageRoute(
                // Construire la page d'inscription.
                builder: (_) => const SignupPage(),
              ),
            );
          },

          // Texte du bouton.
          child: const Text("S'inscrire"),
        ),
      ],
    ),
  );

  // L'utilisateur n'était pas connecté : ne pas autoriser l'ajout.
  return false;
}

// ------------------------------------------------------------
// WIDGET MENU
// ------------------------------------------------------------

// Créer le widget MenuTab avec état.
class MenuTab extends StatefulWidget {
  // Constructeur du widget.
  const MenuTab({super.key});

  // Créer l'objet qui gère l'état du menu.
  @override
  State<MenuTab> createState() => _MenuTabState();
}

// Gérer les données et les actions du menu.
class _MenuTabState extends State<MenuTab> {
  // Liste des pizzas récupérées depuis le backend.
  List<dynamic> _pizzas = [];

  // Ensemble des identifiants des pizzas favorites.
  final Set<int> _favoris = {};

  // Indiquer si le chargement est en cours.
  bool _chargement = true;

  // Contenir un éventuel message d'erreur.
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

  // ----------------------------------------------------------
  // INITIALISATION
  // ----------------------------------------------------------

  // Appeler cette méthode à l'ouverture du menu.
  @override
  void initState() {
    // Initialiser l'état parent.
    super.initState();

    // Charger les pizzas et les favoris.
    _charger();
  }

  // ----------------------------------------------------------
  // CHARGEMENT DES PIZZAS ET FAVORIS
  // ----------------------------------------------------------

  // Récupérer les pizzas et les favoris depuis le backend.
  Future<void> _charger() async {
    // Activer l'indicateur de chargement.
    setState(() {
      // Indiquer que les données sont en cours de chargement.
      _chargement = true;

      // Effacer l'ancien message d'erreur.
      _erreur = null;
    });

    // Gérer les éventuelles erreurs.
    try {
      // Envoyer GET /api/pizzas.
      final r = await ApiClient.get('/pizzas');

      // Envoyer GET /api/favoris.
      final f = await ApiClient.get('/favoris');

      // Vérifier si la page existe encore.
      if (!mounted) return;

      // Vérifier si la requête des pizzas a échoué.
      if (!ApiClient.ok(r)) {
        // Récupérer le message d'erreur.
        setState(() => _erreur = ApiClient.erreur(r));
      } else {
        // Récupérer la liste des pizzas.
        _pizzas = ApiClient.decode(r) as List;

        // Supprimer les anciens favoris de la mémoire.
        _favoris.clear();

        // Vérifier si la requête des favoris a réussi.
        if (ApiClient.ok(f)) {
          // Parcourir les favoris reçus.
          for (final p in ApiClient.decode(f) as List) {
            // Ajouter l'identifiant de chaque favori.
            _favoris.add(p['id'] as int);
          }
        }
      }
    } catch (e) {
      // Afficher un message si le serveur est inaccessible.
      _erreur = 'Impossible de contacter le serveur';
    }

    // Vérifier si la page existe toujours.
    if (mounted) {
      // Désactiver l'indicateur de chargement.
      setState(() => _chargement = false);
    }
  }

  // ----------------------------------------------------------
  // GESTION DES FAVORIS
  // ----------------------------------------------------------

  // Ajouter ou retirer une pizza des favoris.
  Future<void> _basculerFavori(int id) async {
    // Vérifier si l'utilisateur est connecté.
    if (connexionRequise(context)) return;

    // Vérifier si la pizza est déjà dans les favoris.
    final estFavori = _favoris.contains(id);

    // Supprimer le favori s'il existe déjà.
    // Sinon, ajouter la pizza aux favoris.
    final r = estFavori
        ? await ApiClient.delete('/favoris/$id')
        : await ApiClient.post('/favoris/$id');

    // Vérifier si la page existe encore.
    if (!mounted) return;

    // Vérifier si l'opération a réussi.
    if (ApiClient.ok(r)) {
      // Mettre à jour la liste des favoris.
      setState(() {
        // Retirer la pizza si elle était déjà favorite.
        if (estFavori) {
          _favoris.remove(id);
        } else {
          // Ajouter la pizza si elle ne l'était pas.
          _favoris.add(id);
        }
      });
    } else {
      // Afficher le message d'erreur du backend.
      toast(context, ApiClient.erreur(r));
    }
  }

  // ----------------------------------------------------------
  // AJOUT RAPIDE AU PANIER
  // ----------------------------------------------------------

  // Ajouter une pizza avec une taille et une pâte par défaut.
  Future<void> _ajouterRapide(dynamic p) async {
    // Vérifier que l'utilisateur est connecté comme client.
    final autorise =
        await _verifierClientEtDemanderConnexion(context);

    // Si l'utilisateur n'est pas client, arrêter la fonction.
    if (!autorise) return;

    // Vérifier si la page existe encore.
    if (!mounted) return;

    // Envoyer GET /api/tailles pour récupérer les tailles.
    final rt = await ApiClient.get('/tailles');

    // Vérifier si la page existe encore.
    if (!mounted) return;

    // Récupérer les tailles si la requête a réussi.
    final tailles = ApiClient.ok(rt)
        ? ApiClient.decode(rt) as List
        : [];

    // Vérifier si une taille est disponible.
    if (tailles.isEmpty) {
      // Afficher un message d'erreur.
      toast(context, 'Impossible de charger les options');

      // Arrêter la fonction.
      return;
    }

    // Choisir la première taille disponible.
    final taille = tailles.first;

    // Choisir la première pâte disponible.
    final pate = pates.first;

    // Créer et ajouter l'article au panier.
    Cart.instance.add(
      CartItem(
        // Identifiant de la pizza.
        id: p['id'] as int,

        // Nom de la pizza.
        nom: '${p['nom']}',

        // Calculer le prix final.
        prixUnitaire: calculPrix(
          // Prix de base de la pizza.
          base: nombre(p['prix']),

          // Supplément de la taille choisie.
          supplementTaille: nombre(taille['supplement']),

          // Pâte choisie.
          pate: pate,

          // Aucune garniture supplémentaire.
          prixGarnitures: 0.0,
        ),

        // Nom de la taille choisie.
        taille: '${taille['nom']}',

        // Type de pâte choisi.
        pate: pate,

        // Liste vide des garnitures.
        garnitures: <String>[],
      ),
    );

    // Afficher le message de confirmation.
    toast(
      context,
      'Pizza ajoutée au panier (${taille['nom']}, $pate)',
    );
  }

  // ----------------------------------------------------------
  // CRÉATION D'UNE CARTE PIZZA
  // ----------------------------------------------------------

  // Construire l'affichage d'une pizza.
  Widget _carte(dynamic p) {
    // Vérifier si cette pizza est favorite.
    final favori = _favoris.contains(p['id']);

    // Construire le nom du fichier image.
    final fichier =
        '${p['nom']}'.toLowerCase().replaceAll(' ', '_');

    // Définir la forme des boutons.
    final forme = RoundedRectangleBorder(
      // Arrondir les coins.
      borderRadius: BorderRadius.circular(8),
    );

    // Afficher une pizza emoji si l'image est introuvable.
    const emoji = Center(
      child: Text(
        '🍕',
        style: TextStyle(fontSize: 64),
      ),
    );

    // Définir le style du nom de la pizza.
    const titre = TextStyle(
      // Taille du texte.
      fontSize: 20,

      // Mettre le texte en gras.
      fontWeight: FontWeight.bold,

      // Utiliser la couleur dorée.
      color: PizzaColors.or,
    );

    // Retourner le conteneur de la carte.
    return Container(
      // Ajouter une marge intérieure.
      padding: const EdgeInsets.all(12),

      // Définir la décoration de la carte.
      decoration: BoxDecoration(
        // Définir la couleur du fond.
        color: PizzaColors.carte,

        // Arrondir les coins.
        borderRadius: BorderRadius.circular(14),

        // Ajouter une bordure.
        border: Border.all(color: PizzaColors.bordure),
      ),

      // Organiser le contenu verticalement.
      child: Column(
        // Étendre les éléments sur toute la largeur.
        crossAxisAlignment: CrossAxisAlignment.stretch,

        // Contenu de la carte.
        children: [
          // Afficher l'image de la pizza.
          ClipRRect(
            // Arrondir les coins de l'image.
            borderRadius: BorderRadius.circular(10),

            // Définir les dimensions de l'image.
            child: AspectRatio(
              // Définir le rapport largeur/hauteur.
              aspectRatio: 3 / 2,

              // Charger l'image depuis les assets.
              child: Image.asset(
                // Chemin de l'image.
                'assets/images/$fichier.jpg',

                // Adapter l'image au conteneur.
                fit: BoxFit.cover,

                // Afficher un emoji si l'image est introuvable.
                errorBuilder: (_, __, ___) => emoji,
              ),
            ),
          ),

          // Afficher le bouton des favoris.
          IconButton(
            // Appeler la fonction lorsque l'utilisateur clique.
            onPressed: () => _basculerFavori(p['id'] as int),

            // Définir l'icône du bouton.
            icon: Icon(
              // Afficher un cœur plein si la pizza est favorite.
              favori ? Icons.favorite : Icons.favorite_border,

              // Changer la couleur selon l'état du favori.
              color: favori
                  ? const Color(0xFFD00A35)
                  : Colors.white,

              // Définir la taille de l'icône.
              size: 30,
            ),
          ),

          // Afficher le nom de la pizza.
          Text(
            '${p['nom']}',
            textAlign: TextAlign.center,
            style: titre,
          ),

          // Afficher la description de la pizza.
          Text(
            '${p['description'] ?? ''}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),

          // Ajouter un espace vertical.
          const SizedBox(height: 12),

          // Afficher le prix de la pizza.
          Text(
            dt(nombre(p['prix'])),
            textAlign: TextAlign.center,
            style: titre,
          ),

          // Ajouter un espace vertical.
          const SizedBox(height: 8),

          // Centrer le bouton des détails.
          Center(
            // Créer le bouton des détails.
            child: OutlinedButton(
              // Ouvrir la page de détails.
              onPressed: () => Navigator.of(context).push(
                // Créer une nouvelle page.
                MaterialPageRoute(
                  // Transmettre la pizza sélectionnée.
                  builder: (_) => PizzaDetailsPage(pizza: p),
                ),
              ),

              // Définir le style du bouton.
              style: OutlinedButton.styleFrom(
                // Définir la couleur du texte.
                foregroundColor: PizzaColors.or,

                // Définir la couleur de la bordure.
                side: const BorderSide(
                  color: PizzaColors.bordure,
                ),

                // Appliquer la forme définie précédemment.
                shape: forme,
              ),

              // Texte du bouton.
              child: const Text('Voir les détails'),
            ),
          ),

          // Ajouter un espace vertical.
          const SizedBox(height: 10),

          // Créer le bouton d'ajout rapide au panier.
          FilledButton(
            // Appeler la fonction d'ajout rapide.
            onPressed: () => _ajouterRapide(p),

            // Définir le style du bouton.
            style: FilledButton.styleFrom(
              // Couleur de fond rouge.
              backgroundColor: PizzaColors.rouge,

              // Couleur du texte blanc.
              foregroundColor: Colors.white,

              // Appliquer la forme définie précédemment.
              shape: forme,
            ),

            // Texte du bouton.
            child: const Text('Ajouter au panier'),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // CONSTRUCTION DE LA PAGE MENU
  // ----------------------------------------------------------

  // Construire l'interface du menu.
  @override
  Widget build(BuildContext context) {
    // Utiliser le widget Etat pour gérer le chargement et les erreurs.
    return Etat(
      // Transmettre l'état du chargement.
      chargement: _chargement,

      // Transmettre le message d'erreur.
      erreur: _erreur,

      // Permettre de relancer le chargement.
      recharger: _charger,

      // Construire le fond de la page.
      child: Container(
        // Appliquer un dégradé de couleurs.
        decoration: const BoxDecoration(
          // Définir le dégradé vertical.
          gradient: LinearGradient(
            // Commencer en haut.
            begin: Alignment.topCenter,

            // Terminer en bas.
            end: Alignment.bottomCenter,

            // Définir les deux couleurs du dégradé.
            colors: [
              PizzaColors.fondHaut,
              PizzaColors.fondBas,
            ],
          ),
        ),

        // Permettre de rafraîchir la liste en tirant vers le bas.
        child: RefreshIndicator(
          // Recharger les pizzas.
          onRefresh: _charger,

          // Adapter l'affichage à la largeur de l'écran.
          child: LayoutBuilder(
            // Construire le contenu selon la taille disponible.
            builder: (context, box) {
              // Calculer la largeur disponible.
              final largeur =
                  (box.maxWidth - 32).clamp(0.0, 800.0);

              // Utiliser deux colonnes sur les grands écrans.
              final colonnes = largeur >= 560 ? 2 : 1;

              // Calculer la largeur de chaque carte.
              final largeurCarte =
                  (largeur - (colonnes - 1) * 16) / colonnes;

              // Permettre le défilement vertical.
              return SingleChildScrollView(
                // Toujours autoriser le défilement pour RefreshIndicator.
                physics: const AlwaysScrollableScrollPhysics(),

                // Ajouter une marge intérieure.
                padding: const EdgeInsets.all(16),

                // Centrer le contenu.
                child: Center(
                  // Limiter la largeur du menu.
                  child: SizedBox(
                    // Définir la largeur calculée.
                    width: largeur,

                    // Organiser les éléments verticalement.
                    child: Column(
                      // Définir les éléments de la page.
                      children: [
                        // Afficher le titre du menu.
                        const Text(
                          'Nos Pizzas',

                          // Définir le style du titre.
                          style: TextStyle(
                            // Utiliser une police avec empattement.
                            fontFamily: 'serif',

                            // Définir la taille du titre.
                            fontSize: 30,

                            // Mettre le titre en gras.
                            fontWeight: FontWeight.bold,

                            // Utiliser la couleur dorée.
                            color: PizzaColors.or,
                          ),
                        ),

                        // Ajouter un espace vertical.
                        const SizedBox(height: 12),

                        // Créer le bouton Surprise Me.
                        FilledButton(
                          // Ouvrir la fenêtre Surprise Me.
                          onPressed: () =>
                              afficherSurprise(context, _pizzas),

                          // Définir le style du bouton.
                          style: FilledButton.styleFrom(
                            // Utiliser un fond doré.
                            backgroundColor: PizzaColors.orBouton,

                            // Utiliser un texte foncé.
                            foregroundColor: PizzaColors.barre,
                          ),

                          // Texte du bouton.
                          child: const Text('🎲 Surprise Me'),
                        ),

                        // Ajouter un espace vertical.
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

                        // Organiser les cartes sur une ou deux colonnes.
                        Wrap(
                          // Espacement horizontal entre les cartes.
                          spacing: 16,

                          // Espacement vertical entre les lignes.
                          runSpacing: 16,

                          // Construire une carte pour chaque pizza.
                          children: [
                            // Parcourir les pizzas filtrées.
                            for (final p in _pizzasFiltrees)

                              // Définir la largeur de chaque carte.
                              SizedBox(
                                // Appliquer la largeur calculée.
                                width: largeurCarte,

                                // Construire la carte de la pizza.
                                child: _carte(p),
                              ),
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

// ------------------------------------------------------------
// SURPRISE ME - US18
// ------------------------------------------------------------

// Afficher une pizza surprise dans une fenêtre.
Future<void> afficherSurprise(
  // Contexte de la page actuelle.
  BuildContext context,

  // Liste des pizzas disponibles.
  List<dynamic> pizzas,
) async {
  // Vérifier si la liste des pizzas est vide.
  if (pizzas.isEmpty) return;

  // Envoyer GET /api/tailles.
  final rt = await ApiClient.get('/tailles');

  // Envoyer GET /api/garnitures.
  final rg = await ApiClient.get('/garnitures');

  // Vérifier si la page existe encore.
  if (!context.mounted) return;

  // Vérifier si les deux requêtes ont réussi.
  if (!ApiClient.ok(rt) || !ApiClient.ok(rg)) {
    // Afficher un message d'erreur.
    toast(context, 'Impossible de charger les options');

    // Arrêter la fonction.
    return;
  }

  // Récupérer la liste des tailles.
  final tailles = ApiClient.decode(rt) as List;

  // Récupérer la liste des garnitures.
  final garnitures = ApiClient.decode(rg) as List;

  // Vérifier qu'au moins une taille existe.
  if (tailles.isEmpty) {
    // Afficher un message.
    toast(context, 'Aucune taille disponible');

    // Arrêter la fonction.
    return;
  }

  // Créer un générateur de nombres aléatoires.
  final hasard = Random();

  // ----------------------------------------------------------
  // FONCTION DE CRÉATION D'UNE PIZZA SURPRISE
  // ----------------------------------------------------------

  // Créer une pizza surprise avec des choix aléatoires.
  CartItem tirer() {
    // Choisir une pizza au hasard.
    final pizza = pizzas[hasard.nextInt(pizzas.length)];

    // Choisir une taille au hasard.
    final taille = tailles[hasard.nextInt(tailles.length)];

    // Choisir une pâte au hasard.
    final pate = pates[hasard.nextInt(pates.length)];

    // Copier les garnitures disponibles.
    final restantes = List<dynamic>.from(garnitures);

    // Créer une liste vide pour les garnitures choisies.
    final choisies = <dynamic>[];

    // Choisir une ou deux garnitures, selon leur disponibilité.
    final nombreG = min(1 + hasard.nextInt(2), restantes.length);

    // Répéter le choix pour obtenir les garnitures.
    for (var i = 0; i < nombreG; i++) {
      // Choisir une garniture au hasard et la retirer des restantes.
      choisies.add(
        restantes.removeAt(hasard.nextInt(restantes.length)),
      );
    }

    // Calculer le prix final de la pizza.
    final prix = calculPrix(
      // Prix de base de la pizza.
      base: nombre(pizza['prix']),

      // Supplément de la taille.
      supplementTaille: nombre(taille['supplement']),

      // Type de pâte sélectionné.
      pate: pate,

      // Additionner le prix des garnitures choisies.
      prixGarnitures: choisies.fold(
        // Commencer le total à zéro.
        0.0,

        // Ajouter le prix de chaque garniture.
        (s, g) => s + nombre(g['prix']),
      ),
    );

    // Retourner un article prêt à être ajouté au panier.
    return CartItem(
      // Identifiant de la pizza.
      id: pizza['id'] as int,

      // Nom de la pizza.
      nom: '${pizza['nom']}',

      // Prix calculé.
      prixUnitaire: prix,

      // Taille choisie.
      taille: '${taille['nom']}',

      // Pâte choisie.
      pate: pate,

      // Transformer les garnitures en liste de noms.
      garnitures: [
        for (final g in choisies) '${g['nom']}',
      ],
    );
  }

  // Créer la première pizza surprise.
  var courante = tirer();

  // ----------------------------------------------------------
  // AFFICHAGE DE LA FENÊTRE SURPRISE ME
  // ----------------------------------------------------------

  // Afficher une boîte de dialogue.
  await showDialog<void>(
    // Utiliser le contexte de la page.
    context: context,

    // Construire la fenêtre.
    builder: (ctx) => StatefulBuilder(
      // Permettre de mettre à jour la pizza dans la fenêtre.
      builder: (ctx, setLocal) => AlertDialog(
        // Afficher le nom de la pizza surprise.
        title: Text('🎲 ${courante.nom}'),

        // Afficher les informations de la pizza.
        content: Column(
          // Adapter la hauteur au contenu.
          mainAxisSize: MainAxisSize.min,

          // Aligner le texte à gauche.
          crossAxisAlignment: CrossAxisAlignment.start,

          // Contenu de la fenêtre.
          children: [
            // Afficher la taille choisie.
            Text('Taille : ${courante.taille}'),

            // Afficher la pâte choisie.
            Text('Pâte : ${courante.pate}'),

            // Afficher les garnitures choisies.
            Text(
              'Garnitures : ${courante.garnitures.join(', ')}',
            ),

            // Ajouter un espace.
            const SizedBox(height: 8),

            // Afficher le prix total.
            Text(
              dt(courante.prixUnitaire),

              // Définir le style du prix.
              style: const TextStyle(
                // Mettre le prix en gras.
                fontWeight: FontWeight.bold,

                // Définir la taille du prix.
                fontSize: 18,

                // Utiliser la couleur rouge.
                color: PizzaColors.rouge,
              ),
            ),
          ],
        ),

        // Définir les boutons de la fenêtre.
        actions: [
          // Bouton pour tirer une nouvelle surprise.
          TextButton(
            // Exécuter cette action au clic.
            onPressed: () {
              // Mettre à jour la pizza affichée.
              setLocal(() {
                // Tirer une nouvelle pizza surprise.
                courante = tirer();
              });
            },

            // Texte du bouton.
            child: const Text('Relancer'),
          ),

          // Bouton pour ajouter la pizza surprise au panier.
          FilledButton(
            // Exécuter cette action au clic.
            onPressed: () async {
              // Vérifier si le client est connecté.
              final autorise =
                  Session.user != null && Session.role == 'CLIENT';

              // Si le client n'est pas connecté.
              if (!autorise) {
                // Fermer la fenêtre Surprise Me.
                Navigator.of(ctx).pop();

                // Proposer la connexion ou l'inscription.
                await _verifierClientEtDemanderConnexion(context);

                // Ne pas ajouter la pizza au panier.
                return;
              }

              // Ajouter la pizza surprise au panier.
              Cart.instance.add(courante);

              // Fermer la fenêtre Surprise Me.
              Navigator.of(ctx).pop();

              // Afficher le message de confirmation.
              toast(context, 'Pizza ajoutée au panier');
            },

            // Texte du bouton.
            child: const Text('Ajouter au panier'),
          ),
        ],
      ),
    ),
  );
}
