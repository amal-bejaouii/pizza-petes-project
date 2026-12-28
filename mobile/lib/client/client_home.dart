// Fichier : client/client_home.dart
// Accueil du client mobile : barre d'onglets Menu, Favoris, Panier, Commandes et Profil.
// Widgets Material de Flutter
import 'package:flutter/material.dart';

// Panier (pour afficher le nombre de pizzas sur l'onglet)
import '../cart.dart';
// Onglet des commandes (US14, US16, US17)
import 'commandes_tab.dart';
// Onglet des favoris (US15)
import 'favoris_tab.dart';
// Onglet du menu (US02, US08, US18)
import 'menu_tab.dart';
// Onglet du panier (US10 à US13, US09)
import 'panier_tab.dart';
// Onglet du profil (US07)
import 'profil_tab.dart';

// Couleur de la barre
const _barre = Color(0xFF2B050B);
// Couleur dorée
const _or = Color(0xFFF8D38B);

// Page avec état (l'onglet choisi change)
class ClientHome extends StatefulWidget {
  // Constructeur constant
  const ClientHome({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<ClientHome> createState() => _ClientHomeState();
}

// Objet qui garde l'état de la page
class _ClientHomeState extends State<ClientHome> {
  // Numéro de l'onglet affiché (0 = menu)
  int _index = 0;

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Les cinq pages, dans l'ordre des onglets :
    final pages = <Widget>[
      // menu
      const MenuTab(),
      // favoris
      const FavorisTab(),
      // panier
      const PanierTab(),
      // commandes
      const CommandesTab(),
      // profil
      const ProfilTab(),
    ];

    // Structure de la page
    return Scaffold(
      // Barre du haut
      appBar: AppBar(
        // Couleur de fond
        backgroundColor: _barre,
        // Couleur du texte et des icônes
        foregroundColor: Colors.white,
        // Pas de teinte ajoutée par Material
        surfaceTintColor: Colors.transparent,
        // Titre
        title: const Text(
          // Titre de la barre
          "🍕 Pizza Pete's.",
          // Style
          style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold),
        ),
      ),
      // Contenu de la page
      body: pages[_index],
      // Barre d'onglets en bas
      bottomNavigationBar: NavigationBarTheme(
        // Thème de la barre d'onglets :
        data: NavigationBarThemeData(
          // Couleur de fond
          backgroundColor: _barre,
          // couleur de la pastille de l'onglet actif
          indicatorColor: _or,
          // couleur des icônes selon l'état...
          iconTheme: WidgetStateProperty.resolveWith(
            // ... icône...
            (etats) => IconThemeData(
              // Couleur
              color: etats.contains(WidgetState.selected)
                  // ... foncée si l'onglet est sélectionné...
                  ? _barre
                  // ... sinon blanc transparent
                  : Colors.white70,
            ),
          ),
          // style des textes selon l'état...
          labelTextStyle: WidgetStateProperty.resolveWith(
            // Style du texte
            (etats) => TextStyle(
              // Taille du texte
              fontSize: 12,
              // Couleur
              color: etats.contains(WidgetState.selected)
                  // ... doré si sélectionné...
                  ? _or
                  // ... sinon blanc transparent
                  : Colors.white70,
            ),
          ),
        ),
        // Se redessine à chaque changement du panier
        child: ListenableBuilder(
          // Écoute le panier
          listenable: Cart.instance,
          // Barre d'onglets
          builder: (context, _) => NavigationBar(
            // Onglet actuel
            selectedIndex: _index,
            // Au clic : change d'onglet et redessine la page
            onDestinationSelected: (i) => setState(() => _index = i),
            // Liste des onglets
            destinations: [
              // Un onglet
              const NavigationDestination(
                // Icône
                icon: Icon(Icons.local_pizza),
                // Titre
                label: 'Menu',
              ),
              // Un onglet
              const NavigationDestination(
                // Icône
                icon: Icon(Icons.favorite),
                // Titre
                label: 'Favoris',
              ),
              // Un onglet
              NavigationDestination(
                // Pastille avec le nombre de pizzas...
                icon: Badge(
                  // ... visible seulement si le panier n'est pas vide
                  isLabelVisible: Cart.instance.nombre > 0,
                  // ... nombre affiché
                  label: Text('${Cart.instance.nombre}'),
                  // Icône
                  child: const Icon(Icons.shopping_cart),
                ),
                // Titre
                label: 'Panier',
              ),
              // Un onglet
              const NavigationDestination(
                // Icône
                icon: Icon(Icons.receipt_long),
                // Titre
                label: 'Commandes',
              ),
              // Un onglet
              const NavigationDestination(
                // Icône
                icon: Icon(Icons.person),
                // Titre
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
