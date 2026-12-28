// Fichier : admin/gestion_pizzas.dart
// US27 : l'administrateur ajoute, modifie et supprime les pizzas depuis le mobile.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// Widget avec état (son affichage change)
class GestionPizzas extends StatefulWidget {
  // Constructeur constant
  const GestionPizzas({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<GestionPizzas> createState() => _GestionPizzasState();
}

// Objet qui garde l'état de la page
class _GestionPizzasState extends State<GestionPizzas> {
  // Pizzas du menu
  List<dynamic> _pizzas = [];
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
    // Charge le menu dès l'ouverture
    _charger();
  }

  // Charge les pizzas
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
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde la liste
        _pizzas = ApiClient.decode(r) as List;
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

  // pizza == null : ajout
  // Ouvre le formulaire (sans pizza = ajout, avec pizza = modification)
  Future<void> _formulaire([Map? pizza]) async {
    // Champ nom (prérempli en modification)
    final nom = TextEditingController(text: pizza == null ? '' : '${pizza['nom']}');
    // Champ description
    final desc = TextEditingController(text: pizza == null ? '' : '${pizza['description'] ?? ''}');
    // Champ prix
    final prix = TextEditingController(text: pizza == null ? '' : '${nombre(pizza['prix'])}');

    // Attend vrai (Enregistrer) ou faux (Annuler)
    final valide = await showDialog<bool>(
      context: context,
      // Fenêtre de dialogue
      builder: (ctx) => AlertDialog(
        // Titre selon le cas
        title: Text(pizza == null ? 'Ajouter une pizza' : 'Modifier la pizza'),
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
              // Champ description
              TextField(controller: desc, decoration: const InputDecoration(labelText: 'Description')),
              // Champ prix...
              TextField(
                // Contrôleur du champ
                controller: prix,
                // ... clavier numérique avec décimales
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                // Apparence du champ
                decoration: const InputDecoration(labelText: 'Prix (DT)'),
              ),
            ],
          ),
        ),
        // Boutons à droite de la barre
        actions: [
          // Bouton Annuler (renvoie faux)
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          // Bouton Enregistrer (renvoie vrai)
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Enregistrer')),
        ],
      ),
    );

    // Annulé : on arrête
    if (valide != true) return;

    // Corps envoyé :
    final corps = {
      // nom
      'nom': nom.text.trim(),
      // description
      'description': desc.text.trim(),
      // prix (la virgule devient un point)
      'prix': double.tryParse(prix.text.replaceAll(',', '.')),
    };

    // Requête :
    final r = pizza == null
        // POST /api/admin/pizzas pour un ajout...
        ? await ApiClient.post('/admin/pizzas', corps)
        // ... PUT /api/admin/pizzas/{id} pour une modification
        : await ApiClient.put('/admin/pizzas/${pizza['id']}', corps);

    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (400, 401...)
    toast(context, ApiClient.ok(r) ? 'Enregistré' : ApiClient.erreur(r));
    // Réussite : recharge la liste
    if (ApiClient.ok(r)) _charger();
  }

  // Supprime une pizza
  Future<void> _supprimer(Map p) async {
    // Demande une confirmation
    final oui = await showDialog<bool>(
      context: context,
      // Fenêtre de dialogue
      builder: (ctx) => AlertDialog(
        // Titre
        title: const Text('Supprimer cette pizza ?'),
        // Nom de la pizza
        content: Text('${p['nom']}'),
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

    // DELETE /api/admin/pizzas/{id}
    final r = await ApiClient.delete('/admin/pizzas/${p['id']}');
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (409 si la pizza a été commandée)
    toast(context, ApiClient.ok(r) ? 'Pizza supprimée' : ApiClient.erreur(r));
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
      appBar: AppBar(title: const Text('Gestion des pizzas')),
      // Bouton flottant + ...
      floatingActionButton: FloatingActionButton(
        // ... qui ouvre un formulaire vide
        onPressed: () => _formulaire(),
        // Icône
        child: const Icon(Icons.add),
      ),
      // Contenu de la page
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        // Liste défilante
        child: ListView(
          // Marge en bas pour ne pas cacher la dernière pizza sous le bouton
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
          // Liste des éléments enfants
          children: [
            // Une carte par pizza
            for (final p in _pizzas)
              // Carte
              Card(
                // Ligne de liste (titre, sous-titre...)
                child: ListTile(
                  // Emoji pizza
                  leading: const Text('🍕', style: TextStyle(fontSize: 28)),
                  // Nom
                  title: Text('${p['nom']}'),
                  // Description et prix
                  subtitle: Text('${p['description'] ?? ''}\n${dt(nombre(p['prix']))}'),
                  // Sous-titre sur deux lignes
                  isThreeLine: true,
                  // Boutons à droite
                  trailing: Row(
                    // Taille sur l'axe principal
                    mainAxisSize: MainAxisSize.min,
                    // Liste des éléments enfants
                    children: [
                      // Bouton modifier
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => _formulaire(p)),
                      // Bouton supprimer
                      IconButton(icon: const Icon(Icons.delete, color: rouge), onPressed: () => _supprimer(p)),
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
