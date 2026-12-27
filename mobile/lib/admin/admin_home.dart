import 'package:flutter/material.dart';
import '../client/profil_tab.dart';
import '../common.dart';
import 'gestion_commandes.dart';
import 'gestion_parametres.dart';
import 'gestion_pizzas.dart';
import 'gestion_utilisateurs.dart';
import 'statistiques_page.dart';

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  @override
  Widget build(BuildContext context) {
    final u = Session.user ?? {};

    Widget carte(IconData icone, String titre, String sous, Widget page) {
      return Card(
        child: ListTile(
          leading: Icon(icone, color: rouge, size: 32),
          title: Text(titre),
          subtitle: Text(sous),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => page)),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Administration - ${u['prenom'] ?? ''}'),
        actions: [
          IconButton(
              onPressed: () => deconnecter(context),
              icon: const Icon(Icons.logout)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          carte(Icons.receipt_long, 'Gestion des commandes',
              'Statut et affectation aux livreurs', const GestionCommandes()),
          carte(Icons.bar_chart, 'Statistiques',
              'Ventes et pizzas les plus commandées', const StatistiquesPage()),
          carte(Icons.people, 'Gestion des comptes',
              'Clients et livreurs', const GestionUtilisateurs()),
          carte(Icons.local_pizza, 'Gestion des pizzas',
              'Ajouter, modifier, supprimer', const GestionPizzas()),
          carte(Icons.tune, 'Tailles et garnitures',
              'Prix et suppléments', const GestionParametres()),
        ],
      ),
    );
  }
}
