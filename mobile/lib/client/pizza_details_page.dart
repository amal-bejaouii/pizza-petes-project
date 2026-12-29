// Fichier : client/pizza_details_page.dart
// US03 et US08 : détail d'une pizza et personnalisation (taille, pâte, garnitures, quantité) sur mobile.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Panier
import '../cart.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// Page avec état (les choix changent)
class PizzaDetailsPage extends StatefulWidget {
  // Pizza reçue de la page menu
  final Map<String, dynamic> pizza;
  // Constructeur : la pizza est obligatoire
  const PizzaDetailsPage({super.key, required this.pizza});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<PizzaDetailsPage> createState() => _PizzaDetailsPageState();
}

// État de la page
class _PizzaDetailsPageState extends State<PizzaDetailsPage> {
  // Tailles reçues du serveur
  List<dynamic> _tailles = [];
  // Garnitures reçues du serveur
  List<dynamic> _garnitures = [];
  // Taille choisie
  String? _taille;
  // Pâte choisie (Fine par défaut)
  String _pate = 'Fine';
  // Garnitures cochées (ensemble sans doublon)
  final Set<String> _choisies = {};
  // Quantité choisie
  int _quantite = 1;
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
    // Charge les options dès l'ouverture
    _charger();
  }

  // Charge les tailles et les garnitures
  Future<void> _charger() async {
    // try : gestion des erreurs
    try {
      // GET /api/tailles
      final rt = await ApiClient.get('/tailles');
      // GET /api/garnitures
      final rg = await ApiClient.get('/garnitures');
      // Page fermée : on arrête
      if (!mounted) return;
      // Si une requête échoue...
      if (!ApiClient.ok(rt) || !ApiClient.ok(rg)) {
        // ... message
        _erreur = 'Impossible de charger les options';
      // Sinon...
      } else {
        // ... garde les tailles
        _tailles = ApiClient.decode(rt) as List;
        // ... garde les garnitures
        _garnitures = ApiClient.decode(rg) as List;
        // S'il y a des tailles...
        if (_tailles.isNotEmpty) {
          // ... cherche la taille Moyenne
          final moyenne = _tailles.where((t) => t['nom'] == 'Moyenne');
          // ... et la choisit par défaut (sinon la première)
          _taille = '${(moyenne.isNotEmpty ? moyenne.first : _tailles.first)['nom']}';
        }
      }
    // Serveur injoignable...
    } catch (e) {
      // ... message
      _erreur = 'Impossible de contacter le serveur';
    }
    // Fin du chargement
    if (mounted) setState(() => _chargement = false);
  }

  // Prix calculé à chaque affichage (getter)
  double get _prix {
    // prix de base de la pizza
    final base = nombre(widget.pizza['prix']);
    // taille choisie
    final t = _tailles.where((t) => t['nom'] == _taille);
    // son supplément (0 si introuvable)
    final supplement = t.isEmpty ? 0.0 : nombre(t.first['supplement']);
    // somme des garnitures cochées :
    final prixG = _garnitures
        // garde seulement celles qui sont cochées...
        .where((g) => _choisies.contains(g['nom']))
        // ... et additionne leurs prix
        .fold(0.0, (s, g) => s + nombre(g['prix']));
    // calcul final (cart.dart) :
    return calculPrix(
        // base
        base: base,
        // taille
        supplementTaille: supplement,
        // pâte
        pate: _pate,
        // garnitures
        prixGarnitures: prixG);
  }

  // Ajoute la pizza personnalisée au panier
  void _ajouter() {
    // Visiteur sans compte : on arrête
    if (connexionRequise(context)) return;
    // Ajoute un article :
    Cart.instance.add(CartItem(
      // identifiant
      id: widget.pizza['id'] as int,
      // nom
      nom: '${widget.pizza['nom']}',
      // prix calculé
      prixUnitaire: _prix,
      // taille (Moyenne par défaut)
      taille: _taille ?? 'Moyenne',
      // pâte
      pate: _pate,
      // garnitures cochées
      garnitures: _choisies.toList(),
      // quantité
      quantite: _quantite,
    ));
    // Message
    toast(context, 'Ajoutée au panier');
    // Retour au menu
    Navigator.of(context).pop();
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Structure de la page
    return Scaffold(
      // Barre du haut avec le nom de la pizza
      appBar: AppBar(title: Text('${widget.pizza['nom']}')),
      // Widget commun : chargement, erreur ou contenu
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        // Liste défilante
        child: ListView(
          // Marge intérieure
          padding: const EdgeInsets.all(16),
          // Liste des éléments enfants
          children: [
            // Coupe les coins arrondis
            ClipRRect(
              // Coins arrondis
              borderRadius: BorderRadius.circular(12),
              // Contenu
              child: AspectRatio(
                aspectRatio: 16 / 9,
                // Image du dossier assets
                child: Image.asset(
                  // Chemin de l'image de la pizza
                  imagePizza(widget.pizza['nom']),
                  // Ajustement de l'image
                  fit: BoxFit.cover,
                  // Si l'image manque : emoji
                  errorBuilder: (_, __, ___) => const Center(
                      // Texte affiché
                      child: Text('🍕', style: TextStyle(fontSize: 64))),
                ),
              ),
            ),
            // Espace vertical
            const SizedBox(height: 12),
            // Description de la pizza
            Text('${widget.pizza['description'] ?? ''}',
                // Alignement du texte
                textAlign: TextAlign.center),
            // Espace vertical
            const SizedBox(height: 16),
            // Titre « Taille »
            const Text('Taille',
                // Style
                style: TextStyle(fontWeight: FontWeight.bold)),
            // Éléments qui passent à la ligne si besoin
            Wrap(
              // Espace entre les éléments
              spacing: 8,
              // Liste des éléments enfants
              children: [
                // Une pastille par taille
                for (final t in _tailles)
                  // Pastille de choix unique
                  ChoiceChip(
                    // Texte : nom et supplément...
                    label: Text(
                        // ... avec le signe + si positif
                        '${t['nom']} (${nombre(t['supplement']) >= 0 ? '+' : ''}${dt(nombre(t['supplement']))})'),
                    // Sélectionnée si c'est la taille choisie
                    selected: _taille == t['nom'],
                    // Au clic : choisit cette taille
                    onSelected: (_) => setState(() => _taille = '${t['nom']}'),
                  ),
              ],
            ),
            // Espace vertical
            const SizedBox(height: 16),
            // Titre « Pâte »
            const Text('Pâte', style: TextStyle(fontWeight: FontWeight.bold)),
            // Éléments qui passent à la ligne si besoin
            Wrap(
              // Espace entre les éléments
              spacing: 8,
              // Liste des éléments enfants
              children: [
                // Une pastille par pâte
                for (final p in pates)
                  // Pastille de choix unique
                  ChoiceChip(
                    // Texte : Épaisse avec son supplément, ou Fine
                    label: Text(p == 'Épaisse' ? 'Épaisse (+${dt(prixPateEpaisse)})' : p),
                    // Sélectionnée si c'est la pâte choisie
                    selected: _pate == p,
                    // Au clic : choisit cette pâte
                    onSelected: (_) => setState(() => _pate = p),
                  ),
              ],
            ),
            // Espace vertical
            const SizedBox(height: 16),
            // Titre « Garnitures »
            const Text('Garnitures',
                // Style
                style: TextStyle(fontWeight: FontWeight.bold)),
            // Éléments qui passent à la ligne si besoin
            Wrap(
              // Espace entre les éléments
              spacing: 8,
              // Liste des éléments enfants
              children: [
                // Une pastille par garniture
                for (final g in _garnitures)
                  // Pastille à cocher (plusieurs choix)
                  FilterChip(
                    // Texte : nom et prix
                    label: Text('${g['nom']} (+${dt(nombre(g['prix']))})'),
                    // Cochée si elle est dans les choix
                    selected: _choisies.contains(g['nom']),
                    // Au clic : ajoute...
                    onSelected: (v) => setState(() => v
                        // ... si on coche...
                        ? _choisies.add('${g['nom']}')
                        // ... ou retire si on décoche
                        : _choisies.remove('${g['nom']}')),
                  ),
              ],
            ),
            // Espace vertical
            const SizedBox(height: 16),
            // Ligne de la quantité
            Row(
              // Alignement des éléments sur l'axe principal
              mainAxisAlignment: MainAxisAlignment.center,
              // Liste des éléments enfants
              children: [
                // Bouton - ...
                IconButton(
                    // ... actif seulement si la quantité est supérieure à 1...
                    onPressed: _quantite > 1
                        // ... retire 1...
                        ? () => setState(() => _quantite--)
                        // ... sinon désactivé
                        : null,
                    // Icône
                    icon: const Icon(Icons.remove_circle_outline)),
                // Quantité actuelle
                Text('$_quantite', style: const TextStyle(fontSize: 20)),
                // Bouton + ...
                IconButton(
                    // ... ajoute 1
                    onPressed: () => setState(() => _quantite++),
                    // Icône
                    icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
            // Espace vertical
            const SizedBox(height: 8),
            // Bouton d'ajout au panier...
            FilledButton(
              // ... désactivé tant qu'aucune taille n'est choisie
              onPressed: _taille == null ? null : _ajouter,
              // ... avec le prix total (prix x quantité)
              child: Text('Ajouter au panier - ${dt(_prix * _quantite)}'),
            ),
          ],
        ),
      ),
    );
  }
}
