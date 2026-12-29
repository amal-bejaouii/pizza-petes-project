// Fichier : client/profil_tab.dart
// Profil du client mobile : informations, modification du profil (US07) et déconnexion.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Presse-papiers (bouton Copier des codes promo)
import 'package:flutter/services.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Panier
import '../cart.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';
// Page d'accueil (après la déconnexion)
import '../accueil_page.dart';

// Deconnexion commune a tous les roles
// Fonction de déconnexion utilisée par tous les rôles
Future<void> deconnecter(BuildContext context) async {
  // try : le serveur peut être éteint
  try {
    // POST /api/logout (détruit la session)
    await ApiClient.post('/logout');
  // Erreur ignorée : on déconnecte quand même l'application
  } catch (_) {}
  // Oublie l'utilisateur
  Session.user = null;
  // Vide le panier
  Cart.instance.vider();
  // Page fermée : on arrête
  if (!context.mounted) return;
  // Ouvre l'accueil et supprime toutes les pages précédentes...
  Navigator.of(context).pushAndRemoveUntil(
    // ... (page d'accueil)...
    MaterialPageRoute(builder: (_) => const AccueilPage()),
    // ... (aucune page gardée)
    (route) => false,
  );
}

// Widget avec état (son affichage change)
class ProfilTab extends StatefulWidget {
  // Constructeur constant
  const ProfilTab({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<ProfilTab> createState() => _ProfilTabState();
}

// Objet qui garde l'état de la page
class _ProfilTabState extends State<ProfilTab> {
  // Codes promo valides du client (null tant qu'ils ne sont pas chargés)
  List<Map<String, dynamic>>? _codes;

  // Au chargement de l'onglet : demande les codes promo du client
  @override
  void initState() {
    super.initState();
    if (Session.role == 'CLIENT') _chargerCodes();
  }

  // GET /api/promo/mes-codes (avec la session)
  Future<void> _chargerCodes() async {
    try {
      final r = await ApiClient.get('/promo/mes-codes');
      if (!mounted || !ApiClient.ok(r)) return;
      final liste = ApiClient.decode(r) as List;
      setState(() => _codes = [for (final c in liste) Map<String, dynamic>.from(c as Map)]);
    } catch (_) {
      // Serveur injoignable : la carte ne s'affiche pas
    }
  }

  // Texte de la condition d'un code (« dès 30.000 DT », « jusqu'au 31/01/2027 »)
  String _condition(Map<String, dynamic> c) {
    final morceaux = <String>[];
    if (nombre(c['minimum']) > 0) morceaux.add('dès ${dt(nombre(c['minimum']))}');
    if (c['date_fin'] != null) {
      morceaux.add("jusqu'au ${'${c['date_fin']}'.split('-').reversed.join('/')}");
    }
    return morceaux.isEmpty ? 'sur toute commande' : morceaux.join(', ');
  }

  // Carte « Mes codes promo » : un ticket par code, avec un bouton Copier
  Widget _carteCodes() {
    final codes = _codes;
    if (codes == null || codes.isEmpty) return const SizedBox.shrink();
    return Card(
      color: const Color(0xFF4A1015),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('🎟️ Mes codes promo',
                style: TextStyle(
                    color: Color(0xFFF8D38B),
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Saisissez un code dans votre panier.',
                style: TextStyle(color: Colors.white70)),
            for (final c in codes)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF8D38B)),
                ),
                child: Row(
                  children: [
                    Text('-${c['pourcentage']} %',
                        style: const TextStyle(
                            color: Color(0xFF7EE08A),
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${c['code']}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5)),
                          Text(_condition(c),
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copier',
                      icon: const Icon(Icons.copy, color: Color(0xFFF8D38B)),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: '${c['code']}'));
                        if (mounted) toast(context, 'Code ${c['code']} copié');
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // US07 : modifier ses informations personnelles
  // Fonction asynchrone (attend le serveur)
  Future<void> _modifier() async {
    // Utilisateur connecté (objet vide si absent)
    final u = Session.user ?? {};
    // Champ nom prérempli
    final nom = TextEditingController(text: '${u['nom'] ?? ''}');
    // Champ prénom prérempli
    final prenom = TextEditingController(text: '${u['prenom'] ?? ''}');
    // Champ username prérempli
    final username = TextEditingController(text: '${u['username'] ?? ''}');
    // Champ téléphone prérempli
    final tel = TextEditingController(text: '${u['telephone'] ?? ''}');

    // Ouvre une fenêtre et attend vrai (Enregistrer) ou faux (Annuler)
    final valide = await showDialog<bool>(
      context: context,
      // Fenêtre de dialogue
      builder: (ctx) => AlertDialog(
        // Titre
        title: const Text('Modifier mon profil'),
        // Contenu défilant
        content: SingleChildScrollView(
          // Éléments en colonne
          child: Column(
            // Taille sur l'axe principal
            mainAxisSize: MainAxisSize.min,
            // Liste des éléments enfants
            children: [
              // Champ nom
              TextField(
                  // Contrôleur du champ
                  controller: nom,
                  // Apparence du champ
                  decoration: const InputDecoration(labelText: 'Nom')),
              // Champ prénom
              TextField(
                  // Contrôleur du champ
                  controller: prenom,
                  // Apparence du champ
                  decoration: const InputDecoration(labelText: 'Prénom')),
              // Champ username
              TextField(
                  // Contrôleur du champ
                  controller: username,
                  // Décoration
                  decoration:
                      // Apparence du champ
                      const InputDecoration(labelText: "Nom d'utilisateur")),
              // Champ téléphone
              TextField(
                  // Contrôleur du champ
                  controller: tel,
                  // Type de clavier
                  keyboardType: TextInputType.phone,
                  // Apparence du champ
                  decoration: const InputDecoration(labelText: 'Téléphone')),
            ],
          ),
        ),
        // Boutons à droite de la barre
        actions: [
          // Bouton Annuler...
          TextButton(
              // ... ferme et renvoie faux
              onPressed: () => Navigator.of(ctx).pop(false),
              // Texte affiché
              child: const Text('Annuler')),
          // Bouton Enregistrer...
          FilledButton(
              // ... ferme et renvoie vrai
              onPressed: () => Navigator.of(ctx).pop(true),
              // Texte affiché
              child: const Text('Enregistrer')),
        ],
      ),
    );

    // Annulé ou page fermée : on arrête
    if (valide != true || !mounted) return;

    // try : gestion des erreurs
    try {
      // PUT /api/profile/{id} avec :
      final r = await ApiClient.put('/profile/${u['id']}', {
        // nom
        'nom': nom.text,
        // prénom
        'prenom': prenom.text,
        // username
        'username': username.text,
        // téléphone
        'telephone': tel.text,
      });
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... lit les valeurs enregistrées
        final d = ApiClient.decode(r);
        // ... met à jour l'affichage :
        setState(() {
          // nouvel utilisateur dans Session :
          Session.user = {
            // anciennes informations...
            ...u,
            // ... nouveau nom
            'nom': d['nom'],
            // ... nouveau prénom
            'prenom': d['prenom'],
            // ... nouveau username
            'username': d['username'],
            // ... nouveau téléphone
            'telephone': d['telephone'],
          };
        });
        // Message de succès
        toast(context, 'Profil modifié avec succès');
      // Sinon...
      } else {
        // ... message d'erreur du serveur (400, 409)
        toast(context, ApiClient.erreur(r));
      }
    // Serveur injoignable...
    } catch (_) {
      // ... message
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Utilisateur connecté
    final u = Session.user ?? {};
    // Liste défilante
    return ListView(
      // Marge intérieure
      padding: const EdgeInsets.all(16),
      // Liste des éléments enfants
      children: [
        // Grande icône de profil
        const Center(child: Icon(Icons.account_circle, size: 80, color: rouge)),
        // Centre le contenu
        Center(
          // Prénom et nom
          child: Text('${u['prenom'] ?? ''} ${u['nom'] ?? ''}',
              // Style
              style:
                  // Style du texte
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ),
        // Espace vertical
        const SizedBox(height: 16),
        // Ligne du username
        ListTile(
            // Élément à gauche
            leading: const Icon(Icons.alternate_email),
            // Titre
            title: Text('${u['username'] ?? ''}')),
        // Ligne du téléphone
        ListTile(
            // Élément à gauche
            leading: const Icon(Icons.phone),
            // Titre
            title: Text('${u['telephone'] ?? ''}')),
        // Espace vertical
        const SizedBox(height: 16),
        // Carte des codes promo (clients seulement)
        _carteCodes(),
        // Seulement pour un client : bouton de modification
        if (Session.role == 'CLIENT') ...[
          // Bouton avec icône...
          FilledButton.icon(
            // ... qui ouvre la fenêtre de modification
            onPressed: _modifier,
            // Icône
            icon: const Icon(Icons.edit),
            // Texte affiché
            label: const Text('Modifier mon profil'),
          ),
          // Espace vertical
          const SizedBox(height: 8),
        ],
        // Bouton de déconnexion...
        OutlinedButton.icon(
          // ... qui appelle deconnecter
          onPressed: () => deconnecter(context),
          // Icône
          icon: const Icon(Icons.logout),
          // Texte affiché
          label: const Text('Se déconnecter'),
        ),
      ],
    );
  }
}
