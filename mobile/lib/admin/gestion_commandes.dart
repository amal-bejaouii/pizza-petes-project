// Fichier : admin/gestion_commandes.dart
// US29 : gestion des commandes (filtres, détail, statut) et US30 : affectation aux livreurs, sur mobile.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// US29 (gérer les commandes) et US30 (affecter aux livreurs)
// Widget avec état (son affichage change)
class GestionCommandes extends StatefulWidget {
  // Constructeur constant
  const GestionCommandes({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<GestionCommandes> createState() => _GestionCommandesState();
}

// Objet qui garde l'état de la page
class _GestionCommandesState extends State<GestionCommandes> {
  // Commandes reçues
  List<dynamic> _commandes = [];
  // Livreurs reçus
  List<dynamic> _livreurs = [];
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;
  // Filtre choisi (En cours par défaut)
  String _filtre = 'EN_COURS';

  // Statuts d'une commande terminée
  static const _terminees = ['Livree', 'Recuperee', 'Annulee'];

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Charge les données dès l'ouverture
    _charger();
  }

  // Charge les commandes et les livreurs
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
      // GET /api/admin/commandes
      final r = await ApiClient.get('/admin/commandes');
      // GET /api/admin/livreurs
      final rl = await ApiClient.get('/admin/livreurs');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde les commandes
        _commandes = ApiClient.decode(r) as List;
        // ... et les livreurs si reçus
        if (ApiClient.ok(rl)) _livreurs = ApiClient.decode(rl) as List;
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

  // Commandes à afficher selon le filtre (getter)
  List<dynamic> get _filtrees {
    // Garde les commandes qui respectent la condition :
    return _commandes.where((c) {
      // vrai si la commande est terminée
      final termine = _terminees.contains('${c['statut']}');
      // En cours : pas terminée
      if (_filtre == 'EN_COURS') return !termine;
      // À affecter :
      if (_filtre == 'A_AFFECTER') {
        // pas terminée...
        return !termine &&
            // ... en livraison...
            c['modeReception'] == 'LIVRAISON' &&
            // ... et sans livreur
            c['livreurId'] == null;
      }
      // Terminées
      if (_filtre == 'TERMINEES') return termine;
      // Toutes
      return true;
    // En liste
    }).toList();
  }

  // Change le statut d'une commande
  Future<void> _changerStatut(int id, String statut) async {
    // PUT /api/admin/commandes/{id}/statut
    final r = await ApiClient.put('/admin/commandes/$id/statut', {'statut': statut});
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (409 si terminée)
    toast(context, ApiClient.ok(r) ? 'Statut mis à jour' : ApiClient.erreur(r));
    // Réussite : recharge la liste
    if (ApiClient.ok(r)) _charger();
  }

  // Affecte un livreur (null = retirer)
  Future<void> _affecter(int id, int? livreurId) async {
    // PUT /api/admin/commandes/{id}/livreur
    final r = await ApiClient.put('/admin/commandes/$id/livreur', {'livreurId': livreurId});
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur
    toast(context, ApiClient.ok(r) ? 'Affectation enregistrée' : ApiClient.erreur(r));
    // Réussite : recharge la liste
    if (ApiClient.ok(r)) _charger();
  }

  // Ouvre le détail d'une commande en bas de l'écran
  Future<void> _ouvrir(Map c) async {
    // Détail avec les pizzas (null si non reçu)
    Map<String, dynamic>? detail;
    // try : gestion des erreurs
    try {
      // GET /api/admin/commandes/{id}
      final r = await ApiClient.get('/admin/commandes/${c['id']}');
      // Si reçu : on garde le détail
      if (ApiClient.ok(r)) detail = Map<String, dynamic>.from(ApiClient.decode(r));
    // Erreur ignorée : on affiche quand même la commande
    } catch (_) {}
    // Page fermée : on arrête
    if (!mounted) return;

    // Statuts proposés :
    final etapes = [
      // étapes du mode de la commande...
      ...((c['etapes'] as List?) ?? []).map((e) => '$e'),
      // ... plus l'annulation
      'Annulee',
    ];
    // Vrai si la commande est terminée
    final termine = _terminees.contains('${c['statut']}');
    // Vrai si c'est une livraison
    final livraison = c['modeReception'] == 'LIVRAISON';

    // Ouvre un panneau en bas de l'écran
    await showModalBottomSheet(
      context: context,
      // Le panneau peut prendre de la hauteur
      isScrollControlled: true,
      // Évite les bords de l'écran
      builder: (ctx) => SafeArea(
        // Ajoute une marge autour
        child: Padding(
          // Marge intérieure
          padding: const EdgeInsets.all(16),
          // Contenu défilant
          child: SingleChildScrollView(
            // Éléments en colonne
            child: Column(
              // Taille sur l'axe principal
              mainAxisSize: MainAxisSize.min,
              // Alignement perpendiculaire des éléments
              crossAxisAlignment: CrossAxisAlignment.start,
              // Liste des éléments enfants
              children: [
                // Numéro de la commande
                Text('Commande n°${c['id']}',
                    // Style
                    style: const TextStyle(
                        // Taille du texte
                        fontSize: 20, fontWeight: FontWeight.bold)),
                // Espace vertical
                const SizedBox(height: 8),
                // Client et téléphone
                Text('Client : ${c['client']} (${c['clientTelephone'] ?? ''})'),
                // Date
                Text('Date : ${dateCourte(c['date'])}'),
                // Adresse pour une livraison...
                Text(livraison
                    // ... (adresse)...
                    ? 'Livraison : ${c['adresseLivraison'] ?? ''}'
                    // ... ou retrait sur place
                    : 'Retrait sur place'),
                // Total
                Text('Total : ${dt(nombre(c['total']))}',
                    // Style
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                // Trait de séparation
                const Divider(),
                // Une ligne par pizza :
                for (final a in (detail?['articles'] as List? ?? []))
                  // quantité et nom...
                  Text('${a['quantite']} x ${a['pizzaNom']} '
                      // ... taille et pâte...
                      '(${a['taille'] ?? ''}, ${a['pate'] ?? ''})'
                      // ... garnitures s'il y en a
                      '${(a['garnitures'] ?? '').toString().isEmpty ? '' : ' + ${a['garnitures']}'}'),
                // Trait de séparation
                const Divider(),
                // Commande terminée...
                if (termine)
                  // ... statut seul
                  Text('Statut : ${libStatut('${c['statut']}')} (terminée)')
                // ... sinon les outils :
                else ...[
                  // titre « Statut »
                  const Text('Statut',
                      // Style
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  // Éléments qui passent à la ligne si besoin
                  Wrap(
                    // Espace entre les éléments
                    spacing: 8,
                    // Liste des éléments enfants
                    children: [
                      // une pastille par statut possible
                      for (final s in etapes)
                        // pastille de choix unique
                        ChoiceChip(
                          // texte du statut
                          label: Text(libStatut(s)),
                          // sélectionnée si c'est le statut actuel
                          selected: s == c['statut'],
                          // au clic :
                          onSelected: (_) {
                            // ferme le panneau
                            Navigator.of(ctx).pop();
                            // envoie le nouveau statut
                            _changerStatut(c['id'] as int, s);
                          },
                        ),
                    ],
                  ),
                  // Pour une livraison :
                  if (livraison) ...[
                    // Espace vertical
                    const SizedBox(height: 12),
                    // titre « Livreur »
                    const Text('Livreur',
                        // Style
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    // liste déroulante des livreurs
                    DropdownButton<int?>(
                      // Prend toute la largeur
                      isExpanded: true,
                      // livreur actuel s'il existe dans la liste...
                      value: _livreurs.any((l) => l['id'] == c['livreurId'])
                          // ... (son id)...
                          ? c['livreurId'] as int?
                          // ... sinon aucun
                          : null,
                      // texte d'aide
                      hint: const Text('Choisir un livreur'),
                      // choix :
                      items: [
                        // aucun livreur...
                        const DropdownMenuItem<int?>(
                            // ... (valeur null)
                            value: null, child: Text('Aucun livreur')),
                        // un choix par livreur...
                        for (final l in _livreurs)
                          // ... (son id)...
                          DropdownMenuItem<int?>(
                            // Valeur
                            value: l['id'] as int,
                            // ... avec son nom et ses livraisons en cours
                            child: Text('${l['prenom']} ${l['nom']} '
                                // (suite du texte)
                                '(${l['livraisons_en_cours']} en cours)'),
                          ),
                      ],
                      // au changement :
                      onChanged: (v) {
                        // ferme le panneau
                        Navigator.of(ctx).pop();
                        // enregistre l'affectation
                        _affecter(c['id'] as int, v);
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Commandes filtrées
    final liste = _filtrees;
    // Structure de la page
    return Scaffold(
      // Barre du haut
      appBar: AppBar(
        // Titre
        title: const Text('Gestion des commandes'),
        // Boutons à droite de la barre
        actions: [
          // Bouton d'actualisation
          IconButton(onPressed: _charger, icon: const Icon(Icons.refresh)),
        ],
      ),
      // Contenu de la page
      body: Column(
        // Liste des éléments enfants
        children: [
          // Ligne de filtres défilant horizontalement
          SingleChildScrollView(
            // Sens du défilement
            scrollDirection: Axis.horizontal,
            // Marge intérieure
            padding: const EdgeInsets.all(8),
            // Éléments en ligne
            child: Row(
              // Liste des éléments enfants
              children: [
                // Une pastille par filtre :
                for (final f in const [
                  // en cours
                  ['EN_COURS', 'En cours'],
                  // à affecter
                  ['A_AFFECTER', 'À affecter'],
                  // terminées
                  ['TERMINEES', 'Terminées'],
                  // toutes
                  ['TOUTES', 'Toutes'],
                ])
                  // Ajoute une marge autour
                  Padding(
                    // Marge intérieure
                    padding: const EdgeInsets.only(right: 8),
                    // pastille de choix unique
                    child: ChoiceChip(
                      // texte du filtre
                      label: Text(f[1]),
                      // sélectionnée si c'est le filtre choisi
                      selected: _filtre == f[0],
                      // au clic : change le filtre
                      onSelected: (_) => setState(() => _filtre = f[0]),
                    ),
                  ),
              ],
            ),
          ),
          // Prend la place restante
          Expanded(
            // Contenu
            child: Etat(
              chargement: _chargement,
              erreur: _erreur,
              recharger: _charger,
              // Aucune commande : message...
              child: liste.isEmpty
                  // ... au centre
                  ? const Center(child: Text('Aucune commande'))
                  // ... sinon la liste (tirer pour actualiser)
                  : RefreshIndicator(
                      // Action d'actualisation
                      onRefresh: _charger,
                      // Liste défilante construite élément par élément
                      child: ListView.builder(
                        // Marge intérieure
                        padding: const EdgeInsets.all(8),
                        // Nombre d'éléments
                        itemCount: liste.length,
                        // Construit la ligne i
                        itemBuilder: (_, i) {
                          // commande numéro i
                          final c = liste[i];
                          // vrai si c'est une livraison
                          final livraison = c['modeReception'] == 'LIVRAISON';
                          // carte de la commande
                          return Card(
                            // Ligne de liste (titre, sous-titre...)
                            child: ListTile(
                              // icône :
                              leading: Icon(
                                // livreur pour une livraison...
                                livraison
                                    // ... (livraison)...
                                    ? Icons.delivery_dining
                                    // ... magasin pour un retrait
                                    : Icons.storefront,
                                // Couleur
                                color: rouge,
                              ),
                              // numéro, client et total
                              title: Text(
                                  'N°${c['id']} - ${c['client']}  •  ${dt(nombre(c['total']))}'),
                              // date, statut...
                              subtitle: Text(
                                // (morceaux de texte collés)
                                '${dateCourte(c['date'])}\n'
                                '${libStatut('${c['statut']}')}'
                                // ... livreur ou « Retrait »
                                '${livraison ? '  •  Livreur : ${c['livreur'] ?? 'non affecté'}' : '  •  Retrait'}',
                              ),
                              // Sous-titre sur deux lignes
                              isThreeLine: true,
                              // Élément à droite
                              trailing: const Icon(Icons.chevron_right),
                              // au toucher : ouvre le détail
                              onTap: () => _ouvrir(c),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
