import 'package:flutter/material.dart';

import '../cart.dart';
import 'commandes_tab.dart';
import 'favoris_tab.dart';
import 'menu_tab.dart';
import 'panier_tab.dart';
import 'profil_tab.dart';

const _barre = Color(0xFF2B050B);
const _or = Color(0xFFF8D38B);

class ClientHome extends StatefulWidget {
  const ClientHome({super.key});

  @override
  State<ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends State<ClientHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const MenuTab(),
      const FavorisTab(),
      const PanierTab(),
      const CommandesTab(),
      const ProfilTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _barre,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          "🍕 Pizza Pete's.",
          style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold),
        ),
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: _barre,
          indicatorColor: _or,
          iconTheme: WidgetStateProperty.resolveWith(
            (etats) => IconThemeData(
              color: etats.contains(WidgetState.selected)
                  ? _barre
                  : Colors.white70,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (etats) => TextStyle(
              fontSize: 12,
              color: etats.contains(WidgetState.selected)
                  ? _or
                  : Colors.white70,
            ),
          ),
        ),
        child: ListenableBuilder(
          listenable: Cart.instance,
          builder: (context, _) => NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.local_pizza),
                label: 'Menu',
              ),
              const NavigationDestination(
                icon: Icon(Icons.favorite),
                label: 'Favoris',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: Cart.instance.nombre > 0,
                  label: Text('${Cart.instance.nombre}'),
                  child: const Icon(Icons.shopping_cart),
                ),
                label: 'Panier',
              ),
              const NavigationDestination(
                icon: Icon(Icons.receipt_long),
                label: 'Commandes',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
