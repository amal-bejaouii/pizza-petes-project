// Fichier : livreur/livreur_home.dart
// US20 : accueil du livreur mobile, liste de ses missions.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Fonction deconnecter (dans profil_tab)
import '../client/profil_tab.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';
// Page de détail d'une mission
import 'detail_livraison_page.dart';

// Widget avec état (son affichage change)
class LivreurHome extends StatefulWidget {
  // Constructeur constant
  const LivreurHome({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<LivreurHome> createState() => _LivreurHomeState();
}

// Objet qui garde l'état de la page
class _LivreurHomeState extends State<LivreurHome> {
  // Missions reçues
  List<dynamic> _missions = [];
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
    // Charge les missions dès l'ouverture
    _charger();
  }

  // Charge les missions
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
      // GET /api/livreur/commandes
      final r = await ApiClient.get('/livreur/commandes');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde les missions
        _missions = ApiClient.decode(r) as List;
      // Sinon...
      } else {
        // ... message d'erreur (401 si pas livreur)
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

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Livreur connecté
    final u = Session.user ?? {};
    // Structure de la page
    return Scaffold(
      // Barre du haut
      appBar: AppBar(
        // Titre avec le prénom du livreur
        title: Text('Mes missions - ${u['prenom'] ?? ''}'),
        // Boutons à droite de la barre
        actions: [
          // Bouton d'actualisation
          IconButton(onPressed: _charger, icon: const Icon(Icons.refresh)),
          // Bouton de déconnexion...
          IconButton(
              // ... qui appelle deconnecter
              onPressed: () => deconnecter(context),
              // Icône
              icon: const Icon(Icons.logout)),
        ],
      ),
      // Contenu de la page
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        // Aucune mission : message...
        child: _missions.isEmpty
            // ... au centre
            ? const Center(child: Text('Aucune mission attribuée'))
            // ... sinon la liste (tirer pour actualiser)
            : RefreshIndicator(
                // Action d'actualisation
                onRefresh: _charger,
                // Liste défilante
                child: ListView(
                  // Marge intérieure
                  padding: const EdgeInsets.all(12),
                  // Liste des éléments enfants
                  children: [
                    // Une carte par mission
                    for (final m in _missions)
                      // Carte
                      Card(
                        // Ligne de liste (titre, sous-titre...)
                        child: ListTile(
                          // Icône du livreur
                          leading: const Icon(Icons.delivery_dining, color: rouge),
                          // Numéro et total...
                          title: Text(
                              'Commande n°${m['id']} · ${dt(nombre(m['total']))}'),
                          // Nombre de pizzas, date...
                          subtitle: Text(
                              // ... et statut
                              '${m['nombrePizzas']} pizza(s) · ${dateCourte(m['date'])}\n${libStatut('${m['statut']}')}'),
                          // Sous-titre sur deux lignes
                          isThreeLine: true,
                          // Élément à droite
                          trailing: const Icon(Icons.chevron_right),
                          // Au toucher :
                          onTap: () async {
                            // ouvre le détail de la mission...
                            await Navigator.of(context).push(MaterialPageRoute(
                                // Construit le contenu
                                builder: (_) =>
                                    // ... avec son numéro
                                    DetailLivraisonPage(id: m['id'] as int)));
                            // ... puis recharge la liste au retour
                            _charger();
                          },
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
