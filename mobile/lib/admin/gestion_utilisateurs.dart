// Fichier : admin/gestion_utilisateurs.dart
// US26 : l'administrateur modifie et supprime les comptes clients et livreurs depuis le mobile.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// Widget avec état (son affichage change)
class GestionUtilisateurs extends StatefulWidget {
  // Constructeur constant
  const GestionUtilisateurs({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<GestionUtilisateurs> createState() => _GestionUtilisateursState();
}

// Objet qui garde l'état de la page
class _GestionUtilisateursState extends State<GestionUtilisateurs> {
  // Comptes reçus
  List<dynamic> _users = [];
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
    // Charge les comptes dès l'ouverture
    _charger();
  }

  // Charge les comptes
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
      // GET /api/admin/utilisateurs
      final r = await ApiClient.get('/admin/utilisateurs');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde la liste
        _users = ApiClient.decode(r) as List;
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

  // Ouvre le formulaire de modification d'un compte
  Future<void> _modifier(Map u) async {
    // Champ nom prérempli
    final nom = TextEditingController(text: '${u['nom']}');
    // Champ prénom prérempli
    final prenom = TextEditingController(text: '${u['prenom']}');
    // Champ username prérempli
    final username = TextEditingController(text: '${u['username']}');
    // Champ téléphone prérempli
    final tel = TextEditingController(text: '${u['telephone']}');
    // Rôle actuel
    var role = '${u['role']}';

    // Attend vrai (Enregistrer) ou faux (Annuler)
    final valide = await showDialog<bool>(
      context: context,
      // StatefulBuilder : la fenêtre se redessine quand le rôle change
      builder: (ctx) => StatefulBuilder(
        // Fenêtre de dialogue
        builder: (ctx, setLocal) => AlertDialog(
          // Titre
          title: const Text('Modifier le compte'),
          // Contenu défilant
          content: SingleChildScrollView(
            // Éléments en colonne
            child: Column(
              // Taille sur l'axe principal
              mainAxisSize: MainAxisSize.min,
              // Liste des éléments enfants
              children: [
                // Champ nom
                TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom')),
                // Champ prénom
                TextField(controller: prenom, decoration: const InputDecoration(labelText: 'Prénom')),
                // Champ username
                TextField(controller: username, decoration: const InputDecoration(labelText: "Nom d'utilisateur")),
                // Champ téléphone
                TextField(controller: tel, decoration: const InputDecoration(labelText: 'Téléphone')),
                // Espace vertical
                const SizedBox(height: 8),
                // Liste déroulante du rôle
                DropdownButton<String>(
                  // rôle choisi
                  value: role,
                  // Prend toute la largeur
                  isExpanded: true,
                  // choix possibles :
                  items: const [
                    // Client
                    DropdownMenuItem(value: 'CLIENT', child: Text('Client')),
                    // Livreur
                    DropdownMenuItem(value: 'LIVREUR', child: Text('Livreur')),
                  ],
                  // Au changement : nouveau rôle
                  onChanged: (v) => setLocal(() => role = v ?? role),
                ),
              ],
            ),
          ),
          // Boutons à droite de la barre
          actions: [
            // Bouton Annuler
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
            // Bouton Enregistrer
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );

    // Annulé : on arrête
    if (valide != true) return;

    // PUT /api/admin/utilisateurs/{id} avec :
    final r = await ApiClient.put('/admin/utilisateurs/${u['id']}', {
      // nom
      'nom': nom.text,
      // prénom
      'prenom': prenom.text,
      // username
      'username': username.text,
      // téléphone
      'telephone': tel.text,
      // rôle
      'role': role,
    });
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (400, 409...)
    toast(context, ApiClient.ok(r) ? 'Compte modifié' : ApiClient.erreur(r));
    // Réussite : recharge la liste
    if (ApiClient.ok(r)) _charger();
  }

  // Supprime un compte
  Future<void> _supprimer(Map u) async {
    // Demande une confirmation
    final oui = await showDialog<bool>(
      context: context,
      // Fenêtre de dialogue
      builder: (ctx) => AlertDialog(
        // Titre
        title: const Text('Supprimer ce compte ?'),
        // Nom du compte
        content: Text('${u['prenom']} ${u['nom']}'),
        // Boutons à droite de la barre
        actions: [
          // Bouton Annuler
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          // Bouton Supprimer
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Supprimer')),
        ],
      ),
    );
    // Pas confirmé : on arrête
    if (oui != true) return;

    // DELETE /api/admin/utilisateurs/{id}
    final r = await ApiClient.delete('/admin/utilisateurs/${u['id']}');
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (409 si le compte est encore utilisé)
    toast(context, ApiClient.ok(r) ? 'Compte supprimé' : ApiClient.erreur(r));
    // Réussite : recharge la liste
    if (ApiClient.ok(r)) _charger();
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Structure de la page
    return Scaffold(
      // Barre du haut
      appBar: AppBar(title: const Text('Gestion des comptes')),
      // Contenu de la page
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        // Liste défilante
        child: ListView(
          // Marge intérieure
          padding: const EdgeInsets.all(12),
          // Liste des éléments enfants
          children: [
            // Une carte par compte
            for (final u in _users)
              // Carte
              Card(
                // Ligne de liste (titre, sous-titre...)
                child: ListTile(
                  // Icône selon le rôle
                  leading: Icon(u['role'] == 'LIVREUR' ? Icons.delivery_dining : Icons.person),
                  // Prénom et nom
                  title: Text('${u['prenom']} ${u['nom']}'),
                  // Rôle et téléphone
                  subtitle: Text('${u['role']} · ${u['telephone']}'),
                  // Boutons à droite
                  trailing: Row(
                    // Taille sur l'axe principal
                    mainAxisSize: MainAxisSize.min,
                    // Liste des éléments enfants
                    children: [
                      // Bouton modifier
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _modifier(u)),
                      // Bouton supprimer
                      IconButton(icon: const Icon(Icons.delete, color: rouge), onPressed: () => _supprimer(u)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
