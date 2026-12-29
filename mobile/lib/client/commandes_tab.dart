// Fichier : client/commandes_tab.dart
// Onglet Commandes du client : Suivi (US17, actualisé toutes les 5 s) et Historique (US14) avec Recommander (US16)
// et, en bonus, la note après livraison.
// Timer : action répétée
import 'dart:async';
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Panier
import '../cart.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// Couleur dorée
const _or = Color(0xFFF8D38B);
// Couleur bordeaux
const _bordeaux = Color(0xFF4A0E15);
// Rouge du site
const _rougeWeb = Color(0xFFB01030);

// Texte du mode de réception
String _libMode(dynamic mode) {
  // livraison
  if (mode == 'LIVRAISON') return 'Livraison à domicile';
  // retrait
  if (mode == 'RETRAIT') return 'Retrait sur place';
  // valeur inconnue
  return 'Mode non précisé';
}

// Onglet sans état : il contient deux sous-onglets
class CommandesTab extends StatelessWidget {
  // Constructeur constant
  const CommandesTab({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Contrôleur de sous-onglets...
    return const DefaultTabController(
      // ... deux sous-onglets
      length: 2,
      // Éléments en colonne
      child: Column(
        // Liste des éléments enfants
        children: [
          // Fond de la barre des sous-onglets
          Material(
            // Couleur
            color: Color(0xFF2B050B),
            // Barre des sous-onglets
            child: TabBar(
              // couleur de l'onglet actif
              labelColor: _or,
              // couleur des autres
              unselectedLabelColor: Colors.white70,
              // couleur du trait sous l'onglet actif
              indicatorColor: _or,
              // les deux sous-onglets
              tabs: [Tab(text: 'Suivi'), Tab(text: 'Historique')],
            ),
          ),
          // Le contenu prend le reste de la page
          Expanded(
            // Une vue par sous-onglet : Suivi et Historique
            child: TabBarView(children: [SuiviView(), HistoriqueView()]),
          ),
        ],
      ),
    );
  }
}

// ---------------- Suivi (actualise toutes les 5 secondes) ----------------
// Vue du suivi
class SuiviView extends StatefulWidget {
  // Constructeur constant
  const SuiviView({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<SuiviView> createState() => _SuiviViewState();
}

// Objet qui garde l'état de la page
class _SuiviViewState extends State<SuiviView> {
  // Commandes reçues
  List<dynamic> _commandes = [];
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;
  // Minuteur d'actualisation
  Timer? _timer;

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Premier chargement
    _charger();
    // Puis rechargement toutes les 5 secondes, sans afficher la roue
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _charger(false));
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée quand la page est détruite
  void dispose() {
    // Arrête le minuteur quand on quitte la page
    _timer?.cancel();
    // Appelle la version parente
    super.dispose();
  }

  // Charge le suivi (afficher = montrer la roue ou non)
  Future<void> _charger([bool afficher = true]) async {
    // Affiche la roue si demandé
    if (afficher) setState(() => _chargement = true);
    // try : gestion des erreurs
    try {
      // GET /api/commandes/suivi
      final r = await ApiClient.get('/commandes/suivi');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde les commandes
        _commandes = ApiClient.decode(r) as List;
        // ... pas d'erreur
        _erreur = null;
      // Sinon...
      } else {
        // ... message d'erreur du serveur
        _erreur = ApiClient.erreur(r);
      }
    // Serveur injoignable...
    } catch (e) {
      // ... message
      _erreur = "Impossible d'actualiser";
    }
    // Fin du chargement
    if (mounted) setState(() => _chargement = false);
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Boîte
    return Container(
      // Couleur
      color: const Color(0xFFFDF3EB),
      // Contenu
      child: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        // Liste défilante
        child: ListView(
          // Marge intérieure
          padding: const EdgeInsets.all(16),
          // Liste des éléments enfants
          children: [
            // Titre
            const Text('Suivi de mes commandes',
                // Alignement du texte
                textAlign: TextAlign.center,
                // Style
                style: TextStyle(
                    // Taille du texte
                    fontSize: 22,
                    // Épaisseur du texte
                    fontWeight: FontWeight.bold,
                    // Couleur
                    color: _bordeaux)),
            // Espace vertical
            const SizedBox(height: 16),
            // Aucune commande...
            if (_commandes.isEmpty)
              // ... message
              const Text('Aucune commande', textAlign: TextAlign.center),
            // Une carte de suivi par commande
            for (final c in _commandes) _carteSuivi(c),
          ],
        ),
      ),
    );
  }

  // Fabrique la carte de suivi d'une commande
  Widget _carteSuivi(dynamic c) {
    // Étapes possibles selon le mode (liste vide si absente)
    final etapes = (c['etapes'] as List?)?.cast<String>() ?? <String>[];
    // Position du statut actuel dans les étapes
    final index = etapes.indexOf('${c['statut']}');

    // Boîte
    return Container(
      // Marge extérieure
      margin: const EdgeInsets.only(bottom: 14),
      // Marge intérieure
      padding: const EdgeInsets.all(14),
      // Décoration
      decoration: BoxDecoration(
        // Couleur
        color: Colors.white,
        // Coins arrondis
        borderRadius: BorderRadius.circular(12),
        // Ombres
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10)],
      ),
      // Éléments en colonne
      child: Column(
        // Liste des éléments enfants
        children: [
          // Numéro de la commande
          Text('Commande n° ${c['id']}',
              // Style
              style: const TextStyle(
                  // Taille du texte
                  fontSize: 18,
                  // Épaisseur du texte
                  fontWeight: FontWeight.bold,
                  // Couleur
                  color: _bordeaux)),
          // Espace vertical
          const SizedBox(height: 4),
          // Date, total et mode...
          Text(
              // ... sur une ligne
              '${dateCourte(c['date'])} · ${dt(nombre(c['total']))} · ${_libMode(c['modeReception'])}',
              // Alignement du texte
              textAlign: TextAlign.center,
              // Style
              style: const TextStyle(color: Colors.black54)),
          // Statut actuel
          Text('Statut : ${libStatut('${c['statut']}')}',
              // Style
              style: const TextStyle(
                  // Épaisseur du texte
                  fontWeight: FontWeight.bold, color: Colors.black87)),
          // Espace vertical
          const SizedBox(height: 12),
          // Barre d'avancement
          Row(
            // Alignement perpendiculaire des éléments
            crossAxisAlignment: CrossAxisAlignment.start,
            // Liste des éléments enfants
            children: [
              // Une colonne par étape
              for (var i = 0; i < etapes.length; i++)
                // Prend la place restante
                Expanded(
                  // Éléments en colonne
                  child: Column(
                    // Liste des éléments enfants
                    children: [
                      // Trait de l'étape...
                      Container(
                        // Hauteur
                        height: 5,
                        // ... rouge si l'étape est atteinte, gris sinon
                        color: i <= index ? _rougeWeb : Colors.black12,
                      ),
                      // Espace vertical
                      const SizedBox(height: 6),
                      // Nom de l'étape...
                      Text(libStatut(etapes[i]),
                          // Alignement du texte
                          textAlign: TextAlign.center,
                          // Style
                          style: TextStyle(
                              // Taille du texte
                              fontSize: 11,
                              // couleur...
                              color:
                                  // ... noire si atteinte, grise sinon
                                  i <= index ? Colors.black : Colors.black45,
                              // gras si atteinte...
                              fontWeight: i <= index
                                  ? FontWeight.bold
                                  // ... sinon normal
                                  : FontWeight.normal)),
                    ],
                  ),
                ),
            ],
          ),
          // Si le livreur a donné un état...
          if (c['etatLivraison'] != null)
            // Ajoute une marge autour
            Padding(
              // Marge intérieure
              padding: const EdgeInsets.only(top: 10),
              // ... on l'affiche...
              child: Text(
                  // ... avec son texte
                  'Livreur : ${etatsLivraison['${c['etatLivraison']}'] ?? c['etatLivraison']}',
                  // Style
                  style: const TextStyle(color: Colors.black87)),
            ),
          // Si la commande est livrée...
          if (c['dateLivraison'] != null)
            // ... on affiche la date
            Text('Livrée le ${dateCourte(c['dateLivraison'])}',
                // Style
                style: const TextStyle(color: Colors.black87)),
        ],
      ),
    );
  }
}

// ---------------- Historique + recommander ----------------
// Vue de l'historique
class HistoriqueView extends StatefulWidget {
  // Constructeur constant
  const HistoriqueView({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<HistoriqueView> createState() => _HistoriqueViewState();
}

// Objet qui garde l'état de la page
class _HistoriqueViewState extends State<HistoriqueView> {
  // Commandes du client
  List<dynamic> _commandes = [];
  // Bonus : avis déjà donnés, par numéro de commande
  // Avis par numéro de commande
  final Map<int, dynamic> _avis = {};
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
    // Charge l'historique dès l'ouverture
    _charger();
  }

  // Charge l'historique et les avis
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
      // GET /api/commandes/mes-commandes
      final r = await ApiClient.get('/commandes/mes-commandes');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde les commandes
        _commandes = ApiClient.decode(r) as List;
        // ... puis GET /api/avis/mes-avis
        final ra = await ApiClient.get('/avis/mes-avis');
        // Si les avis sont reçus...
        if (ApiClient.ok(ra)) {
          // ... vide les anciens
          _avis.clear();
          // ... pour chaque avis...
          for (final a in ApiClient.decode(ra) as List) {
            // ... le range sous son numéro de commande
            _avis[a['commandeId'] as int] = a;
          }
        }
      // Sinon...
      } else {
        // ... message d'erreur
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

  // Bonus : noter une commande livrée ou récupérée (1 à 5 étoiles)
  // Ouvre la fenêtre de notation d'une commande
  Future<void> _noter(dynamic c) async {
    // Note choisie (0 = aucune)
    var note = 0;
    // Contrôleur du commentaire
    final commentaire = TextEditingController();

    // Attend vrai (Envoyer) ou faux (Annuler)
    final valide = await showDialog<bool>(
      context: context,
      // StatefulBuilder : la fenêtre se redessine quand on choisit une étoile
      builder: (ctx) => StatefulBuilder(
        // Fenêtre de dialogue
        builder: (ctx, setD) => AlertDialog(
          // Titre
          title: Text('Noter la commande N° ${c['id']}'),
          // Éléments en colonne
          content: Column(
            // Taille sur l'axe principal
            mainAxisSize: MainAxisSize.min,
            // Liste des éléments enfants
            children: [
              // Ligne des étoiles
              Row(
                // Alignement des éléments sur l'axe principal
                mainAxisAlignment: MainAxisAlignment.center,
                // Liste des éléments enfants
                children: [
                  // 5 boutons étoile
                  for (var n = 1; n <= 5; n++)
                    // Bouton icône
                    IconButton(
                      // Au clic : la note devient n
                      onPressed: () => setD(() => note = n),
                      // Icône
                      icon: Icon(
                        // Étoile pleine si n <= note, vide sinon
                        n <= note ? Icons.star : Icons.star_border,
                        // Couleur
                        color: const Color(0xFFD4A84B),
                        // Taille
                        size: 32,
                      ),
                    ),
                ],
              ),
              // Champ du commentaire
              TextField(
                // contrôleur
                controller: commentaire,
                // 500 caractères max
                maxLength: 500,
                // 3 lignes
                maxLines: 3,
                // Apparence du champ
                decoration: const InputDecoration(
                    // Titre du champ
                    labelText: 'Commentaire (facultatif)'),
              ),
            ],
          ),
          // Boutons à droite de la barre
          actions: [
            // Bouton Annuler...
            TextButton(
                // ... ferme et renvoie faux
                onPressed: () => Navigator.of(ctx).pop(false),
                // Texte affiché
                child: const Text('Annuler')),
            // Bouton Envoyer...
            FilledButton(
                // ... désactivé tant qu'aucune étoile n'est choisie
                onPressed: note == 0 ? null : () => Navigator.of(ctx).pop(true),
                // Texte affiché
                child: const Text('Envoyer')),
          ],
        ),
      ),
    );

    // Annulé ou page fermée : on arrête
    if (valide != true || !mounted) return;
    // try : gestion des erreurs
    try {
      // POST /api/commandes/{id}/avis...
      final r = await ApiClient.post('/commandes/${c['id']}/avis',
          // ... avec la note et le commentaire
          {'note': note, 'commentaire': commentaire.text});
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde l'avis (la carte affiche les étoiles)
        setState(() => _avis[c['id'] as int] = ApiClient.decode(r));
        // Message de remerciement
        toast(context, 'Merci pour votre avis !');
      // Sinon...
      } else {
        // ... message d'erreur (400, 409...)
        toast(context, ApiClient.erreur(r));
      }
    // Serveur injoignable...
    } catch (_) {
      // ... message
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
  }

  // Transforme une note en étoiles
  String _etoiles(dynamic note) {
    // Note en entier
    final n = (note as num).toInt();
    // Étoiles pleines puis vides (3 donne ★★★☆☆)
    return '${'★' * n}${'☆' * (5 - n)}';
  }

  // US16 : copier les articles dans le panier aux prix actuels
  // Recommande une ancienne commande
  Future<void> _recommander(dynamic commande) async {
    // try : gestion des erreurs
    try {
      // GET /api/pizzas (prix actuels)
      final rp = await ApiClient.get('/pizzas');
      // GET /api/tailles
      final rt = await ApiClient.get('/tailles');
      // GET /api/garnitures
      final rg = await ApiClient.get('/garnitures');
      // Page fermée : on arrête
      if (!mounted) return;
      // Si une requête échoue...
      if (!ApiClient.ok(rp) || !ApiClient.ok(rt) || !ApiClient.ok(rg)) {
        // ... message...
        toast(context, 'Impossible de vérifier la disponibilité');
        // ... arrêt
        return;
      }

      // Pizzas actuelles
      final pizzas = ApiClient.decode(rp) as List;
      // Tailles actuelles
      final tailles = ApiClient.decode(rt) as List;
      // Garnitures actuelles
      final garnitures = ApiClient.decode(rg) as List;

      // Compteur des articles ajoutés
      var ajoutes = 0;
      // Compteur des articles indisponibles
      var retires = 0;

      // Pour chaque ligne de l'ancienne commande :
      for (final d in commande['details'] as List) {
        // cherche la pizza actuelle
        final pizza = pizzas.where((p) => p['id'] == d['pizzaId']);
        // cherche la taille actuelle
        final taille = tailles.where((t) => t['nom'] == d['taille']);
        // noms des garnitures (texte) :
        final noms = '${d['garnitures'] ?? ''}'
            // découpés à chaque virgule
            .split(',')
            // sans espaces autour
            .map((s) => s.trim())
            // sans les vides
            .where((s) => s.isNotEmpty)
            // en liste
            .toList();
        // prix actuels des garnitures
        final prixG = <double>[];
        // disponible si la pizza et la taille existent encore
        var dispo = pizza.isNotEmpty && taille.isNotEmpty;
        // pour chaque garniture...
        for (final n in noms) {
          // ... cherche-la
          final g = garnitures.where((g) => g['nom'] == n);
          // si elle n'existe plus...
          if (g.isEmpty) {
            // ... l'article n'est pas disponible
            dispo = false;
          // sinon...
          } else {
            // ... on garde son prix actuel
            prixG.add(nombre(g.first['prix']));
          }
        }

        // Article indisponible...
        if (!dispo) {
          // ... on le compte...
          retires++;
          // ... et on passe au suivant
          continue;
        }

        // Ajoute au panier un article :
        Cart.instance.add(CartItem(
          // identifiant
          id: d['pizzaId'] as int,
          // nom
          nom: '${d['pizzaNom']}',
          // prix actuel :
          prixUnitaire: calculPrix(
            // prix de base actuel
            base: nombre(pizza.first['prix']),
            // supplément actuel
            supplementTaille: nombre(taille.first['supplement']),
            // pâte
            pate: '${d['pate']}',
            // somme des garnitures
            prixGarnitures: prixG.fold(0.0, (s, v) => s + v),
          ),
          // taille
          taille: '${d['taille']}',
          // pâte
          pate: '${d['pate']}',
          // garnitures
          garnitures: noms,
          // même quantité qu'avant
          quantite: d['quantite'] as int,
        ));
        // Compte l'article ajouté
        ajoutes++;
      }

      // Message de résultat :
      toast(
          context,
          // tout ajouté...
          retires == 0
              // ... nombre ajouté
              ? 'Articles ajoutés au panier ($ajoutes)'
              // ... ou ajoutés et indisponibles
              : '$ajoutes article(s) ajouté(s), $retires indisponible(s)');
    // Serveur injoignable...
    } catch (e) {
      // ... message
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
  }

  // Fabrique la carte d'une commande de l'historique
  Widget _carte(dynamic c) {
    // Boîte
    return Container(
      // Marge extérieure
      margin: const EdgeInsets.only(bottom: 16),
      // Marge intérieure
      padding: const EdgeInsets.all(16),
      // Décoration
      decoration: BoxDecoration(
        // Couleur
        color: const Color(0xFF3A1417),
        // Coins arrondis
        borderRadius: BorderRadius.circular(12),
        // Bordure
        border: Border.all(color: const Color(0x44F8D38B)),
      ),
      // Éléments en colonne
      child: Column(
        // Alignement perpendiculaire des éléments
        crossAxisAlignment: CrossAxisAlignment.stretch,
        // Liste des éléments enfants
        children: [
          // Numéro de la commande
          Text('Commande N° ${c['id']}',
              // Alignement du texte
              textAlign: TextAlign.center,
              // Style
              style: const TextStyle(
                  // Taille du texte
                  fontSize: 20, fontWeight: FontWeight.bold, color: _or)),
          // Espace vertical
          const SizedBox(height: 8),
          // Date, statut et mode...
          Text(
              // (morceaux de texte collés)
              'Date : ${dateCourte(c['date'])}\n'
              'Statut : ${libStatut('${c['statut']}')}\n'
              'Mode de réception : ${_libMode(c['modeReception'])}',
              // Style
              style: const TextStyle(color: Colors.white, height: 1.6)),
          // Espace vertical
          const SizedBox(height: 10),
          // Sous-titre
          const Text('Détails de la commande',
              // Style
              style: TextStyle(color: _or, fontWeight: FontWeight.bold)),
          // Une ligne par pizza
          for (final d in c['details'] as List)
            // Boîte
            Container(
              // Marge extérieure
              margin: const EdgeInsets.only(top: 8),
              // Marge intérieure
              padding: const EdgeInsets.all(12),
              // Décoration
              decoration: BoxDecoration(
                // Couleur
                color: const Color(0xFF4A2024),
                // Coins arrondis
                borderRadius: BorderRadius.circular(8),
              ),
              // Nom, quantité, taille, pâte, garnitures et prix unitaire
              child: Text(
                  '${d['pizzaNom']} × ${d['quantite']}\n'
                  'Taille : ${d['taille']}\n'
                  'Pâte : ${d['pate']}\n'
                  'Garnitures : ${'${d['garnitures'] ?? ''}'.isEmpty ? 'Aucune' : d['garnitures']}\n'
                  'Prix unitaire : ${dt(nombre(d['prixUnitaire']))}',
                  // Style
                  style: const TextStyle(color: Colors.white70, height: 1.5)),
            ),
          // Espace vertical
          const SizedBox(height: 12),
          // Total
          Text('Total : ${dt(nombre(c['total']))}',
              // Alignement du texte
              textAlign: TextAlign.center,
              // Style
              style: const TextStyle(
                  // Taille du texte
                  fontSize: 19, fontWeight: FontWeight.bold, color: _or)),
          // Espace vertical
          const SizedBox(height: 10),
          // Bouton Recommander
          FilledButton(
            // copie la commande dans le panier
            onPressed: () => _recommander(c),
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
            // Texte affiché
            child: const Text('Recommander'),
          ),
          // Bonus : avis après livraison
          // Seulement pour une commande livrée ou récupérée :
          if (c['statut'] == 'Livree' || c['statut'] == 'Recuperee') ...[
            // Espace vertical
            const SizedBox(height: 10),
            // Déjà notée : étoiles et commentaire...
            if (_avis.containsKey(c['id']))
              // Éléments en colonne
              Column(
                // Liste des éléments enfants
                children: [
                  // étoiles
                  Text(_etoiles(_avis[c['id']]['note']),
                      // Alignement du texte
                      textAlign: TextAlign.center,
                      // Style
                      style: const TextStyle(
                          // Taille du texte
                          fontSize: 24, color: Color(0xFFD4A84B))),
                  // commentaire s'il existe
                  if ('${_avis[c['id']]['commentaire'] ?? ''}'.isNotEmpty)
                    // Texte affiché
                    Text('« ${_avis[c['id']]['commentaire']} »',
                        // Alignement du texte
                        textAlign: TextAlign.center,
                        // Style
                        style: const TextStyle(color: Colors.white70)),
                ],
              )
            // ... sinon bouton de notation
            else
              // Bouton à contour
              OutlinedButton.icon(
                // ouvre la fenêtre de notation
                onPressed: () => _noter(c),
                // Icône
                icon: const Icon(Icons.star, color: Color(0xFFD4A84B)),
                // Texte affiché
                label: const Text('Noter cette commande',
                    // Style
                    style: TextStyle(color: _or)),
                // Bouton à contour
                style: OutlinedButton.styleFrom(
                  // Bordure
                  side: const BorderSide(color: Color(0x44F8D38B)),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Boîte
    return Container(
      // Couleur
      color: const Color(0xFF220507),
      // Contenu
      child: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        // Tirer vers le bas pour actualiser
        child: RefreshIndicator(
          // Tirer vers le bas : recharge l'historique
          onRefresh: _charger,
          // Liste défilante
          child: ListView(
            // Comportement du défilement
            physics: const AlwaysScrollableScrollPhysics(),
            // Marge intérieure
            padding: const EdgeInsets.all(16),
            // Liste des éléments enfants
            children: [
              // Aucune commande...
              if (_commandes.isEmpty)
                // ... message
                const Text('Aucune commande',
                    // Alignement du texte
                    textAlign: TextAlign.center,
                    // Style
                    style: TextStyle(color: Colors.white)),
              // Une carte par commande
              for (final c in _commandes) _carte(c),
            ],
          ),
        ),
      ),
    );
  }
}