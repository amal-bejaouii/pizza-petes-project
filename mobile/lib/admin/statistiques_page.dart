// Fichier : admin/statistiques_page.dart
// US31 : statistiques sur mobile (chiffres, top pizzas, ventes par jour) et avis des clients.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// US31 : statistiques de la pizzeria
// Widget avec état (son affichage change)
class StatistiquesPage extends StatefulWidget {
  // Constructeur constant
  const StatistiquesPage({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<StatistiquesPage> createState() => _StatistiquesPageState();
}

// Objet qui garde l'état de la page
class _StatistiquesPageState extends State<StatistiquesPage> {
  // Statistiques reçues
  Map<String, dynamic>? _stats;
  // Avis reçus
  Map<String, dynamic>? _avis;
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;
  // Période choisie (7 jours par défaut)
  String _jours = '7';

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Charge les statistiques dès l'ouverture
    _charger();
  }

  // Charge les statistiques et les avis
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
      // GET /api/admin/statistiques?jours=...
      final r = await ApiClient.get('/admin/statistiques?jours=$_jours');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde les statistiques
        _stats = Map<String, dynamic>.from(ApiClient.decode(r));
        // ... puis GET /api/admin/avis
        final ra = await ApiClient.get('/admin/avis');
        // Si les avis sont reçus...
        if (ApiClient.ok(ra)) {
          // ... on les garde
          _avis = Map<String, dynamic>.from(ApiClient.decode(ra));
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

  // Fabrique une tuile de chiffre (titre, valeur, icône)
  Widget _tuile(String titre, String valeur, IconData icone) {
    // Carte
    return Card(
      // Ajoute une marge autour
      child: Padding(
        // Marge intérieure
        padding: const EdgeInsets.all(12),
        // Éléments en colonne
        child: Column(
          // Alignement perpendiculaire des éléments
          crossAxisAlignment: CrossAxisAlignment.start,
          // Liste des éléments enfants
          children: [
            // Icône rouge
            Icon(icone, color: rouge),
            // Espace vertical
            const SizedBox(height: 6),
            // Valeur en grand
            Text(valeur,
                // Style
                style:
                    // Style du texte
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            // Titre en gris
            Text(titre, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Statistiques reçues
    final s = _stats;
    // Résumé (objet vide si absent)
    final resume = Map<String, dynamic>.from(s?['resume'] ?? {});
    // Top pizzas (liste vide si absente)
    final top = (s?['topPizzas'] as List?) ?? [];
    // Ventes par jour (liste vide si absente)
    final jours = (s?['ventesParJour'] as List?) ?? [];
    // Plus grande vente d'un jour...
    final maxVentes = jours.fold<double>(
        // ... calculée en parcourant la liste
        0, (m, j) => nombre(j['ventes']) > m ? nombre(j['ventes']) : m);

    // Structure de la page
    return Scaffold(
      // Barre du haut
      appBar: AppBar(title: const Text('Statistiques')),
      // Contenu de la page
      body: Column(
        // Liste des éléments enfants
        children: [
          // Ajoute une marge autour
          Padding(
            // Marge intérieure
            padding: const EdgeInsets.all(8),
            // Boutons de période
            child: SegmentedButton<String>(
              // segments :
              segments: const [
                // 7 jours
                ButtonSegment(value: '7', label: Text('7 jours')),
                // 30 jours
                ButtonSegment(value: '30', label: Text('30 jours')),
                // tout l'historique
                ButtonSegment(value: '0', label: Text('Tout')),
              ],
              // segment sélectionné
              selected: {_jours},
              // au changement :
              onSelectionChanged: (v) {
                // nouvelle période
                setState(() => _jours = v.first);
                // recharge les statistiques
                _charger();
              },
            ),
          ),
          // Prend la place restante
          Expanded(
            // Contenu
            child: Etat(
              chargement: _chargement,
              erreur: _erreur,
              recharger: _charger,
              // Liste défilante
              child: ListView(
                // Marge intérieure
                padding: const EdgeInsets.all(8),
                // Liste des éléments enfants
                children: [
                  // T58 : ventes et nombre de commandes
                  // Grille des tuiles...
                  GridView.count(
                    // ... 2 colonnes
                    crossAxisCount: 2,
                    // prend seulement la place nécessaire
                    shrinkWrap: true,
                    // ne défile pas toute seule (la page défile)
                    physics: const NeverScrollableScrollPhysics(),
                    // proportion des tuiles
                    childAspectRatio: 1.6,
                    // Liste des éléments enfants
                    children: [
                      // Ventes
                      _tuile('Ventes', dt(nombre(resume['ventes'])),
                          Icons.payments),
                      // Commandes
                      _tuile('Commandes', '${resume['commandes'] ?? 0}',
                          Icons.receipt_long),
                      // Panier moyen
                      _tuile('Panier moyen',
                          dt(nombre(resume['panier_moyen'])), Icons.shopping_cart),
                      // Terminées
                      _tuile('Terminées', '${resume['terminees'] ?? 0}',
                          Icons.check_circle),
                      // Livraisons
                      _tuile('Livraisons', '${resume['livraisons'] ?? 0}',
                          Icons.delivery_dining),
                      // Retraits
                      _tuile('Retraits', '${resume['retraits'] ?? 0}',
                          Icons.storefront),
                    ],
                  ),
                  // Espace vertical
                  const SizedBox(height: 12),

                  // T59 : pizzas les plus commandées
                  // Titre
                  const Text('Pizzas les plus commandées',
                      // Style
                      style:
                          // Style du texte
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  // Aucune vente...
                  if (top.isEmpty)
                    // ... message
                    const Padding(
                      // Marge intérieure
                      padding: EdgeInsets.all(8),
                      // Texte affiché
                      child: Text('Aucune vente sur cette période'),
                    ),
                  // Une ligne par pizza du classement
                  for (var i = 0; i < top.length; i++)
                    // Ligne de liste (titre, sous-titre...)
                    ListTile(
                      // Version compacte
                      dense: true,
                      // rond rouge avec le rang
                      leading: CircleAvatar(
                        // Couleur de fond
                        backgroundColor: rouge,
                        // Texte affiché
                        child: Text('${i + 1}',
                            // Style
                            style: const TextStyle(color: Colors.white)),
                      ),
                      // nom
                      title: Text('${top[i]['nom']}'),
                      // quantité vendue
                      subtitle: Text('${top[i]['quantite']} vendue(s)'),
                      // ventes
                      trailing: Text(dt(nombre(top[i]['ventes']))),
                    ),
                  // Espace vertical
                  const SizedBox(height: 12),

                  // Bonus : avis des clients
                  // Si les avis sont chargés :
                  if (_avis != null) ...[
                    // titre
                    const Text('Avis des clients',
                        // Style
                        style: TextStyle(
                            // Taille du texte
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    // aucun avis...
                    if (nombre(_avis!['nombre']) == 0)
                      // ... message
                      const Padding(
                        // Marge intérieure
                        padding: EdgeInsets.all(8),
                        // Texte affiché
                        child: Text('Aucun avis pour le moment'),
                      )
                    // ... sinon :
                    else ...[
                      // moyenne en étoiles
                      ListTile(
                        // Version compacte
                        dense: true,
                        // Élément à gauche
                        leading: const Icon(Icons.star,
                            // Couleur
                            color: Color(0xFFD4A84B), size: 32),
                        // moyenne sur 5
                        title: Text(
                            '${nombre(_avis!['moyenne']).toStringAsFixed(1)} / 5',
                            // Style
                            style: const TextStyle(
                                // Taille du texte
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        // nombre d'avis
                        subtitle: Text('${_avis!['nombre']} avis'),
                      ),
                      // une ligne par avis
                      for (final a in (_avis!['avis'] as List? ?? []))
                        // Ligne de liste (titre, sous-titre...)
                        ListTile(
                          // Version compacte
                          dense: true,
                          // étoiles et client
                          title: Text(
                              '${'★' * (a['note'] as int)}${'☆' * (5 - (a['note'] as int))}  ${a['client']}'),
                          // numéro de commande...
                          subtitle: Text(
                              // (suite)
                              'Commande n°${a['commandeId']}'
                              // ... et commentaire s'il existe
                              '${'${a['commentaire'] ?? ''}'.isEmpty ? '' : '\n« ${a['commentaire']} »'}'),
                        ),
                    ],
                    // Espace vertical
                    const SizedBox(height: 12),
                  ],

                  // T60 : ventes par jour
                  // Titre
                  const Text('Ventes par jour',
                      // Style
                      style:
                          // Style du texte
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  // Espace vertical
                  const SizedBox(height: 4),
                  // Une ligne par jour
                  for (final j in jours)
                    // Ajoute une marge autour
                    Padding(
                      // Marge intérieure
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      // Éléments en ligne
                      child: Row(
                        // Liste des éléments enfants
                        children: [
                          // date au format JJ/MM
                          SizedBox(
                            // Largeur
                            width: 48,
                            // texte :
                            child: Text(
                              // si la date est complète (AAAA-MM-JJ)...
                              '${j['jour']}'.length >= 10
                                  // ... on garde JJ/MM
                                  ? '${'${j['jour']}'.substring(8, 10)}/${'${j['jour']}'.substring(5, 7)}'
                                  // ... sinon telle quelle
                                  : '${j['jour']}',
                              // Style
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          // barre proportionnelle à la vente du jour
                          Expanded(
                            // barre de progression :
                            child: LinearProgressIndicator(
                              // valeur entre 0 et 1...
                              value: maxVentes == 0
                                  // ... 0 si aucune vente...
                                  ? 0
                                  // ... sinon vente / plus grande vente
                                  : nombre(j['ventes']) / maxVentes,
                              // épaisseur
                              minHeight: 10,
                              // rouge
                              color: rouge,
                              // fond gris
                              backgroundColor: Colors.black12,
                            ),
                          ),
                          // montant du jour à droite
                          SizedBox(
                            // Largeur
                            width: 90,
                            // Texte affiché
                            child: Text(dt(nombre(j['ventes'])),
                                // Alignement du texte
                                textAlign: TextAlign.right,
                                // Style
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
