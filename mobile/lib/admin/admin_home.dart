// Fichier : admin/admin_home.dart
// Accueil de l'administrateur mobile : une carte par gestion.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Fonction deconnecter
import '../client/profil_tab.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';
// Gestion des commandes (US29, US30)
import 'gestion_commandes.dart';
// Tailles et garnitures (US28)
import 'gestion_parametres.dart';
// Gestion des pizzas (US27)
import 'gestion_pizzas.dart';
// Gestion des comptes (US26)
import 'gestion_utilisateurs.dart';
// Statistiques (US31)
import 'statistiques_page.dart';

// Widget sans état
class AdminHome extends StatelessWidget {
  // Constructeur constant
  const AdminHome({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Administrateur connecté
    final u = Session.user ?? {};

    // Petite fonction qui fabrique une carte cliquable vers une page
    Widget carte(IconData icone, String titre, String sous, Widget page) {
      // Carte
      return Card(
        // Ligne de liste (titre, sous-titre...)
        child: ListTile(
          // icône rouge
          leading: Icon(icone, color: rouge, size: 32),
          // titre
          title: Text(titre),
          // sous-titre
          subtitle: Text(sous),
          // Élément à droite
          trailing: const Icon(Icons.chevron_right),
          // Au toucher : ouvre la page...
          onTap: () => Navigator.of(context)
              // ... correspondante
              .push(MaterialPageRoute(builder: (_) => page)),
        ),
      );
    }

    // Structure de la page
    return Scaffold(
      // Barre du haut
      appBar: AppBar(
        // Titre avec le prénom
        title: Text('Administration - ${u['prenom'] ?? ''}'),
        // Boutons à droite de la barre
        actions: [
          // Bouton icône
          IconButton(
              // Bouton de déconnexion
              onPressed: () => deconnecter(context),
              // Icône
              icon: const Icon(Icons.logout)),
        ],
      ),
      // Contenu de la page
      body: ListView(
        // Marge intérieure
        padding: const EdgeInsets.all(12),
        // Liste des éléments enfants
        children: [
          // Carte des commandes...
          carte(Icons.receipt_long, 'Gestion des commandes',
              // ... statut et affectation
              'Statut et affectation aux livreurs', const GestionCommandes()),
          // Carte des statistiques...
          carte(Icons.bar_chart, 'Statistiques',
              // ... ventes et top pizzas
              'Ventes et pizzas les plus commandées', const StatistiquesPage()),
          // Carte des comptes...
          carte(Icons.people, 'Gestion des comptes',
              // ... clients et livreurs
              'Clients et livreurs', const GestionUtilisateurs()),
          // Carte des pizzas...
          carte(Icons.local_pizza, 'Gestion des pizzas',
              // ... ajout, modification, suppression
              'Ajouter, modifier, supprimer', const GestionPizzas()),
          // Carte des tailles et garnitures...
          carte(Icons.tune, 'Tailles et garnitures',
              // ... prix et suppléments
              'Prix et suppléments', const GestionParametres()),
        ],
      ),
    );
  }
}
