// Fichier : admin/gestion_parametres.dart
// US28 : l'administrateur gère les garnitures (prix) et les tailles (supplément) depuis le mobile.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// Widget avec état (son affichage change)
class GestionParametres extends StatefulWidget {
  // Constructeur constant
  const GestionParametres({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<GestionParametres> createState() => _GestionParametresState();
}

// Objet qui garde l'état de la page
class _GestionParametresState extends State<GestionParametres> {
  // garnitures : champ "prix" ; tailles : champ "supplement"
  // Liste affichée : garnitures ou tailles
  String _type = 'garnitures';
  // Éléments de la liste affichée
  List<dynamic> _lignes = [];
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;

  // Nom du champ de prix selon la liste
  String get _champ => _type == 'garnitures' ? 'prix' : 'supplement';

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Charge la liste dès l'ouverture
    _charger();
  }

  // Charge la liste choisie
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
      // GET /api/garnitures ou /api/tailles
      final r = await ApiClient.get('/$_type');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde la liste
        _lignes = ApiClient.decode(r) as List;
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

  // Ouvre le formulaire (sans élément = ajout)
  Future<void> _formulaire([Map? ligne]) async {
    // Champ nom prérempli
    final nom = TextEditingController(text: ligne == null ? '' : '${ligne['nom']}');
    // Champ valeur prérempli
    final valeur = TextEditingController(text: ligne == null ? '' : '${nombre(ligne[_champ])}');
    // Libellé du champ selon la liste
    final libelle = _type == 'garnitures' ? 'Prix (DT)' : 'Supplément (DT)';

    // Attend vrai (Enregistrer) ou faux (Annuler)
    final valide = await showDialog<bool>(
      context: context,
      // Fenêtre de dialogue
      builder: (ctx) => AlertDialog(
        // Titre selon le cas
        title: Text(ligne == null ? 'Ajouter' : 'Modifier'),
        // Éléments en colonne
        content: Column(
          // Taille sur l'axe principal
          mainAxisSize: MainAxisSize.min,
          // Liste des éléments enfants
          children: [
            // Champ nom
            TextField(controller: nom, decoration: const InputDecoration(labelText: 'Nom')),
            // Champ valeur...
            TextField(
              // Contrôleur du champ
              controller: valeur,
              // ... clavier numérique avec décimales et signe moins (supplément négatif possible)
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              // ... avec son libellé
              decoration: InputDecoration(labelText: libelle),
            ),
          ],
        ),
        // Boutons à droite de la barre
        actions: [
          // Bouton Annuler
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Annuler')),
          // Bouton Enregistrer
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
      // prix ou supplement (la virgule devient un point)
      _champ: double.tryParse(valeur.text.replaceAll(',', '.')),
    };

    // Requête :
    final r = ligne == null
        // POST /api/admin/{type} pour un ajout...
        ? await ApiClient.post('/admin/$_type', corps)
        // ... PUT /api/admin/{type}/{id} pour une modification
        : await ApiClient.put('/admin/$_type/${ligne['id']}', corps);

    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (400, 409...)
    toast(context, ApiClient.ok(r) ? 'Enregistré' : ApiClient.erreur(r));
    // Réussite : recharge la liste
    if (ApiClient.ok(r)) _charger();
  }

  // Supprime un élément
  Future<void> _supprimer(Map ligne) async {
    // Demande une confirmation
    final oui = await showDialog<bool>(
      context: context,
      // Fenêtre de dialogue
      builder: (ctx) => AlertDialog(
        // Titre
        title: const Text('Supprimer ?'),
        // Nom de l'élément
        content: Text('${ligne['nom']}'),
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

    // DELETE /api/admin/{type}/{id}
    final r = await ApiClient.delete('/admin/$_type/${ligne['id']}');
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur
    toast(context, ApiClient.ok(r) ? 'Supprimé' : ApiClient.erreur(r));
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
      appBar: AppBar(title: const Text('Tailles et garnitures')),
      // Bouton flottant + ...
      floatingActionButton: FloatingActionButton(
        // ... qui ouvre un formulaire vide
        onPressed: () => _formulaire(),
        // Icône
        child: const Icon(Icons.add),
      ),
      // Contenu de la page
      body: Column(
        // Liste des éléments enfants
        children: [
          // Ajoute une marge autour
          Padding(
            // Marge intérieure
            padding: const EdgeInsets.all(12),
            // Deux boutons pour choisir la liste
            child: SegmentedButton<String>(
              // segments :
              segments: const [
                // Garnitures
                ButtonSegment(value: 'garnitures', label: Text('Garnitures')),
                // Tailles
                ButtonSegment(value: 'tailles', label: Text('Tailles')),
              ],
              // segment sélectionné
              selected: {_type},
              // au changement :
              onSelectionChanged: (s) {
                // nouvelle liste...
                _type = s.first;
                // ... rechargée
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
                // Marge en bas pour le bouton flottant
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                // Liste des éléments enfants
                children: [
                  // Une carte par élément
                  for (final l in _lignes)
                    // Carte
                    Card(
                      // Ligne de liste (titre, sous-titre...)
                      child: ListTile(
                        // Nom
                        title: Text('${l['nom']}'),
                        // Prix ou supplément
                        subtitle: Text(dt(nombre(l[_champ]))),
                        // Boutons à droite
                        trailing: Row(
                          // Taille sur l'axe principal
                          mainAxisSize: MainAxisSize.min,
                          // Liste des éléments enfants
                          children: [
                            // Bouton modifier
                            IconButton(icon: const Icon(Icons.edit), onPressed: () => _formulaire(l)),
                            // Bouton supprimer
                            IconButton(icon: const Icon(Icons.delete, color: rouge), onPressed: () => _supprimer(l)),
                          ],
                        ),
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
