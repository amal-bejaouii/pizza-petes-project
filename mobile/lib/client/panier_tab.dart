// Fichier : client/panier_tab.dart
// Panier mobile : quantités, suppression (US11, US12), mode de réception (US09) et validation (US13).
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
// Rouge du site
const _rougeWeb = Color(0xFFBE1E2D);
// Couleur des bordures
const _bordure = Color(0x55F8D38B);

// Widget avec état (son affichage change)
class PanierTab extends StatefulWidget {
  // Constructeur constant
  const PanierTab({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<PanierTab> createState() => _PanierTabState();
}

// Objet qui garde l'état de la page
class _PanierTabState extends State<PanierTab> {
  // Mode choisi (livraison par défaut)
  String _mode = 'LIVRAISON';
  // Contrôleur du champ adresse
  final _adresse = TextEditingController();
  // Vrai pendant l'envoi de la commande
  bool _envoi = false;

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée quand la page est détruite
  void dispose() {
    // Libère la mémoire du contrôleur
    _adresse.dispose();
    // Appelle la version parente
    super.dispose();
  }

  // Valide la commande
  Future<void> _valider() async {
    // Le panier partagé
    final cart = Cart.instance;
    // Panier vide : rien à faire
    if (cart.items.isEmpty) return;

    // Livraison sans adresse...
    if (_mode == 'LIVRAISON' && _adresse.text.trim().isEmpty) {
      // ... message...
      toast(context, "Veuillez saisir l'adresse de livraison");
      // ... arrêt
      return;
    }

    // Affiche l'envoi en cours
    setState(() => _envoi = true);
    // try : gestion des erreurs
    try {
      // POST /api/commandes avec :
      final r = await ApiClient.post('/commandes', {
        // les articles du panier convertis en JSON
        'panier': [for (final i in cart.items) i.toJson()],
        // le mode de réception
        'modeReception': _mode,
        // l'adresse (seulement pour une livraison)
        'adresseLivraison': _mode == 'LIVRAISON' ? _adresse.text.trim() : null,
      });

      // Page fermée : on arrête
      if (!mounted) return;

      // Commande enregistrée...
      if (ApiClient.ok(r)) {
        // ... lit la réponse (numéro et total)
        final d = ApiClient.decode(r);
        // ... vide le panier
        cart.vider();
        // ... vide le champ adresse
        _adresse.clear();
        // ... affiche une fenêtre de confirmation
        await showDialog<void>(
          context: context,
          // fenêtre :
          builder: (ctx) => AlertDialog(
            // titre
            title: const Text('Commande confirmée ✅'),
            // texte avec...
            content: Text(
                // ... le numéro et le total
                'Commande n°${d['commandeId']}\nTotal : ${dt(nombre(d['total']))}'),
            // Boutons à droite de la barre
            actions: [
              // Bouton texte
              TextButton(
                  // bouton OK qui ferme la fenêtre
                  onPressed: () => Navigator.of(ctx).pop(),
                  // Texte affiché
                  child: const Text('OK')),
            ],
          ),
        );
      // Sinon...
      } else {
        // ... message d'erreur du serveur
        toast(context, ApiClient.erreur(r));
      }
    // Serveur injoignable...
    } catch (e) {
      // ... message
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
    // Fin de l'envoi
    if (mounted) setState(() => _envoi = false);
  }

  // Décoration commune des cadres (fond modifiable)
  BoxDecoration _cadre([Color fond = const Color(0xFF3A1417)]) => BoxDecoration(
        // couleur de fond
        color: fond,
        // coins arrondis
        borderRadius: BorderRadius.circular(12),
        // bordure dorée
        border: Border.all(color: _bordure),
      );

  // Fabrique un bouton - ou +
  Widget _boutonQte(String signe, VoidCallback action) => SizedBox(
        // Largeur
        width: 36,
        // Hauteur
        height: 36,
        // Bouton plein
        child: FilledButton(
          // action au clic
          onPressed: action,
          // Bouton plein
          style: FilledButton.styleFrom(
            // sans marge intérieure
            padding: EdgeInsets.zero,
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
          child: Text(signe, style: const TextStyle(fontSize: 20)),
        ),
      );

  // Fabrique un choix de mode (livraison ou retrait)
  Widget _choix(String valeur, String texte) {
    // Vrai si ce mode est choisi
    final actif = _mode == valeur;
    // Zone cliquable
    return InkWell(
      // Au clic : choisit ce mode
      onTap: () => setState(() => _mode = valeur),
      // Boîte
      child: Container(
        // Marge intérieure
        padding: const EdgeInsets.all(14),
        // Fond plus clair si choisi
        decoration: _cadre(actif ? const Color(0xFF5A2327) : Colors.transparent),
        // Éléments en ligne
        child: Row(
          // Liste des éléments enfants
          children: [
            // Icône
            Icon(
              // Rond plein si choisi, vide sinon
              actif ? Icons.radio_button_checked : Icons.radio_button_off,
              // Couleur
              color: actif ? _or : Colors.white,
            ),
            // Espace horizontal
            const SizedBox(width: 10),
            // Texte affiché
            Text(texte,
                // Style
                style: const TextStyle(
                    // Couleur
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Boîte
    return Container(
      // Décoration
      decoration: const BoxDecoration(
        // Dégradé de couleurs
        gradient: LinearGradient(
          // Début du dégradé
          begin: Alignment.topCenter,
          // Fin du dégradé
          end: Alignment.bottomCenter,
          // Couleurs du dégradé
          colors: [Color(0xFF3A0A10), Color(0xFF220507)],
        ),
      ),
      // Se redessine à chaque changement du panier
      child: ListenableBuilder(
        // Écoute le panier
        listenable: Cart.instance,
        // Construit le contenu
        builder: (context, _) {
          // Le panier
          final cart = Cart.instance;

          // Panier vide...
          if (cart.items.isEmpty) {
            // ... message au centre
            return const Center(
              // Texte affiché
              child: Text('Votre panier est vide',
                  // Style
                  style: TextStyle(color: Colors.white, fontSize: 18)),
            );
          }

          // Sinon la liste :
          return ListView(
            // Marge intérieure
            padding: const EdgeInsets.all(16),
            // Liste des éléments enfants
            children: [
              // Titre
              const Text('Validation de la commande',
                  // Alignement du texte
                  textAlign: TextAlign.center,
                  // Style
                  style: TextStyle(
                      // Police
                      fontFamily: 'serif',
                      // Taille du texte
                      fontSize: 26,
                      // Épaisseur du texte
                      fontWeight: FontWeight.bold,
                      // Couleur
                      color: _or)),
              // Espace vertical
              const SizedBox(height: 6),
              // Sous-titre
              const Text('Récapitulatif de votre commande',
                  // Alignement du texte
                  textAlign: TextAlign.center,
                  // Style
                  style: TextStyle(color: Colors.white, fontSize: 16)),
              // Espace vertical
              const SizedBox(height: 16),
              // Une carte par article
              for (final i in cart.items)
                // Boîte
                Container(
                  // Marge extérieure
                  margin: const EdgeInsets.only(bottom: 12),
                  // Marge intérieure
                  padding: const EdgeInsets.all(14),
                  // Décoration
                  decoration: _cadre(),
                  // Éléments en colonne
                  child: Column(
                    // Alignement perpendiculaire des éléments
                    crossAxisAlignment: CrossAxisAlignment.start,
                    // Liste des éléments enfants
                    children: [
                      // Éléments en ligne
                      Row(
                        // Liste des éléments enfants
                        children: [
                          // Prend la place restante
                          Expanded(
                            // Nom de la pizza
                            child: Text(i.nom,
                                // Style
                                style: const TextStyle(
                                    // Couleur
                                    color: _or,
                                    // Taille du texte
                                    fontSize: 20,
                                    // Épaisseur du texte
                                    fontWeight: FontWeight.bold)),
                          ),
                          // Bouton qui retire l'article
                          IconButton(
                            // Icône
                            icon: const Icon(Icons.close,
                                // Couleur
                                color: Colors.redAccent),
                            // retire l'article du panier
                            onPressed: () => cart.retirer(i),
                          ),
                        ],
                      ),
                      // Taille, pâte, garnitures...
                      Text(
                        // (morceaux de texte collés automatiquement)
                        'Taille : ${i.taille}\nPâte : ${i.pate}\n'
                        'Garnitures : ${i.garnitures.isEmpty ? 'Aucune' : i.garnitures.join(', ')}\n'
                        // ... et prix unitaire
                        'Prix : ${dt(i.prixUnitaire)}',
                        // Style
                        style: const TextStyle(
                            // Couleur
                            color: Colors.white70, height: 1.5),
                      ),
                      // Espace vertical
                      const SizedBox(height: 10),
                      // Ligne de la quantité
                      Row(
                        // Liste des éléments enfants
                        children: [
                          // Bouton - (retire 1 ; à 0 l'article disparaît)
                          _boutonQte('−', () => cart.changerQuantite(i, -1)),
                          // Ajoute une marge autour
                          Padding(
                            // Marge intérieure
                            padding:
                                // Marges
                                const EdgeInsets.symmetric(horizontal: 14),
                            // Quantité actuelle
                            child: Text('${i.quantite}',
                                // Style
                                style: const TextStyle(
                                    // Couleur
                                    color: Colors.white, fontSize: 18)),
                          ),
                          // Bouton + (ajoute 1)
                          _boutonQte('+', () => cart.changerQuantite(i, 1)),
                          // Espace flexible qui pousse le sous-total à droite
                          const Spacer(),
                          // Sous-total (prix x quantité)
                          Text(dt(i.prixUnitaire * i.quantite),
                              // Style
                              style: const TextStyle(
                                  // Couleur
                                  color: Colors.white,
                                  // Épaisseur du texte
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              // Cadre du mode de réception
              Container(
                // Marge intérieure
                padding: const EdgeInsets.all(14),
                // Décoration
                decoration: _cadre(),
                // Éléments en colonne
                child: Column(
                  // Alignement perpendiculaire des éléments
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  // Liste des éléments enfants
                  children: [
                    // Titre
                    const Text('Mode de réception',
                        // Alignement du texte
                        textAlign: TextAlign.center,
                        // Style
                        style: TextStyle(
                            // Couleur
                            color: _or,
                            // Taille du texte
                            fontSize: 18,
                            // Épaisseur du texte
                            fontWeight: FontWeight.bold)),
                    // Espace vertical
                    const SizedBox(height: 12),
                    // Choix livraison
                    _choix('LIVRAISON', 'Livraison à domicile'),
                    // Espace vertical
                    const SizedBox(height: 10),
                    // Choix retrait
                    _choix('RETRAIT', 'Retrait sur place'),
                    // Seulement pour une livraison :
                    if (_mode == 'LIVRAISON') ...[
                      // Espace vertical
                      const SizedBox(height: 12),
                      // champ de l'adresse
                      TextField(
                        // Contrôleur du champ
                        controller: _adresse,
                        // Style
                        style: const TextStyle(color: Colors.black87),
                        // Apparence du champ
                        decoration: InputDecoration(
                          // texte d'aide
                          hintText: 'Adresse de livraison',
                          // Fond rempli
                          filled: true,
                          // Couleur du fond
                          fillColor: const Color(0xFFFFF8F6),
                          // Bordure
                          border: OutlineInputBorder(
                              // Coins arrondis
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Espace vertical
              const SizedBox(height: 14),
              // Cadre du total
              Container(
                // Marge intérieure
                padding: const EdgeInsets.all(18),
                // Décoration
                decoration: _cadre(const Color(0xFF4A2220)),
                // Montant total du panier
                child: Text('Montant total : ${dt(cart.total)}',
                    // Alignement du texte
                    textAlign: TextAlign.center,
                    // Style
                    style: const TextStyle(
                        // Couleur
                        color: _or,
                        // Taille du texte
                        fontSize: 21,
                        // Épaisseur du texte
                        fontWeight: FontWeight.bold)),
              ),
              // Espace vertical
              const SizedBox(height: 14),
              // Bouton de validation...
              FilledButton(
                // ... désactivé pendant l'envoi
                onPressed: _envoi ? null : _valider,
                // Bouton plein
                style: FilledButton.styleFrom(
                  // Couleur de fond
                  backgroundColor: _rougeWeb,
                  // Couleur du texte et des icônes
                  foregroundColor: Colors.white,
                  // Marge intérieure
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  // Forme
                  shape: RoundedRectangleBorder(
                      // Coins arrondis
                      borderRadius: BorderRadius.circular(10)),
                ),
                // Texte « ... » pendant l'envoi
                child: Text(_envoi ? '...' : 'Valider ma commande'),
              ),
            ],
          );
        },
      ),
    );
  }
}