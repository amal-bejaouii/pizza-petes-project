// Fichier : common.dart
// Constantes et petits outils partagés par toutes les pages mobiles.
// Widgets Material
import 'package:flutter/material.dart';
// Page de connexion (pour connexionRequise)
import 'login_page.dart';

// Rouge de Pizza Pete's
const rouge = Color(0xFFA3232B);

// Affiche un montant : 12.5 donne « 12.500 DT »
String dt(num v) => '${v.toStringAsFixed(3)} DT';

// Convertit une valeur JSON (nombre ou texte) en double ; 0 si impossible
double nombre(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

// Texte affiché pour chaque statut :
const statutLibelles = {
  // Confirmee
  'Confirmee': 'Confirmée',
  // En preparation
  'En preparation': 'En préparation',
  // Prete
  'Prete': 'Prête',
  // En livraison
  'En livraison': 'En livraison',
  // Livree
  'Livree': 'Livrée',
  // Recuperee
  'Recuperee': 'Récupérée',
  // Annulee
  'Annulee': 'Annulée',
};

// Renvoie le texte du statut (ou le statut lui-même s'il est inconnu)
String libStatut(String s) => statutLibelles[s] ?? s;

// Texte affiché pour chaque état du livreur :
const etatsLivraison = {
  // en route
  'EN_ROUTE': 'En route',
  // proche
  'PROCHE': 'Proche',
  // arrivé
  'ARRIVE': 'Arrivé',
  // retard
  'RETARD': 'En retard',
  // client injoignable
  'CLIENT_INJOIGNABLE': 'Client injoignable',
};

// Affiche un petit message en bas de l'écran
void toast(BuildContext context, String message) {
  // Gestionnaire des messages de la page...
  ScaffoldMessenger.of(context)
    // ... cache le message précédent...
    ..hideCurrentSnackBar()
    // ... et affiche le nouveau
    ..showSnackBar(SnackBar(content: Text(message)));
}

// Date "2026-12-18T11:29:16.000+00:00" -> "18/12/2026 11:29"
// Transforme une date du serveur en texte court
String dateCourte(dynamic v) {
  // Pas de date : texte vide
  if (v == null) return '';
  // Lit la date et la passe à l'heure locale
  final d = DateTime.tryParse('$v')?.toLocal();
  // Date illisible : on l'affiche telle quelle
  if (d == null) return '$v';
  // Petite fonction : 5 devient « 05 »
  String deux(int n) => n.toString().padLeft(2, '0');
  // Assemble jour/mois/année heure:minute
  return '${deux(d.day)}/${deux(d.month)}/${d.year} ${deux(d.hour)}:${deux(d.minute)}';
}

// Utilisateur connecté, gardé pour toute l'application
class Session {
  // Ses informations (null si personne n'est connecté)
  static Map<String, dynamic>? user;
  // Son rôle
  static String role = 'CLIENT';
}

// Ecran de chargement / erreur / contenu
// Widget qui affiche soit le chargement, soit l'erreur, soit le contenu
class Etat extends StatelessWidget {
  // Vrai pendant le chargement
  final bool chargement;
  // Message d'erreur (null si aucun)
  final String? erreur;
  // Contenu à afficher
  final Widget child;
  // Fonction « Réessayer » (facultative)
  final VoidCallback? recharger;

  // Constructeur avec paramètres nommés
  const Etat({
    // clé du widget
    super.key,
    // chargement obligatoire
    required this.chargement,
    // erreur obligatoire
    required this.erreur,
    // contenu obligatoire
    required this.child,
    // réessayer facultatif
    this.recharger,
  });

  // Redéfinit build
  @override
  // Décrit l'affichage
  Widget build(BuildContext context) {
    // Chargement : roue au centre
    if (chargement) return const Center(child: CircularProgressIndicator());
    // Erreur...
    if (erreur != null) {
      // ... affichée au centre...
      return Center(
        // ... avec une marge...
        child: Padding(
          // ... de 24 pixels...
          padding: const EdgeInsets.all(24),
          // ... dans une colonne :
          child: Column(
            // aussi petite que possible
            mainAxisSize: MainAxisSize.min,
            // éléments :
            children: [
              // le message
              Text(erreur!, textAlign: TextAlign.center),
              // un espace
              const SizedBox(height: 12),
              // si une fonction est fournie...
              if (recharger != null)
                // ... un bouton « Réessayer »
                OutlinedButton(
                    // qui la relance
                    onPressed: recharger, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
    }
    // Sinon : le contenu
    return child;
  }
}

// Image d'une pizza : assets/images/<nom en minuscules, espaces -> _>.jpg
// Chemin de l'image d'une pizza :
String imagePizza(dynamic nom) =>
    // « 4 Fromages » donne assets/images/4_fromages.jpg
    'assets/images/${'$nom'.toLowerCase().replaceAll(' ', '_')}.jpg';

// Visiteur sans compte : il peut voir le menu mais pas commander
// Vérifie qu'un client est connecté avant d'ajouter au panier
bool connexionRequise(BuildContext context) {
  // Client connecté : pas besoin de connexion
  if (Session.user != null && Session.role == 'CLIENT') return false;
  // Sinon message...
  toast(context,
      // ... (texte)
      'Connectez-vous ou créez un compte client pour ajouter des pizzas au panier.');
  // ... et ouverture de la page de connexion
  Navigator.of(context)
      // ... (nouvelle page)
      .push(MaterialPageRoute(builder: (_) => const LoginPage()));
  // Renvoie vrai : l'action est bloquée
  return true;
}
