import 'package:flutter/material.dart';
import '../cart.dart';
import 'commandes_tab.dart';
import 'favoris_tab.dart';
import 'menu_tab.dart';
import 'panier_tab.dart';
import 'profil_tab.dart';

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
      appBar: AppBar(title: const Text("Pizza Pete's")),
      body: pages[_index],
      bottomNavigationBar: ListenableBuilder(
        listenable: Cart.instance,
        builder: (context, _) => NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            const NavigationDestination(
                icon: Icon(Icons.local_pizza), label: 'Menu'),
            const NavigationDestination(
                icon: Icon(Icons.favorite), label: 'Favoris'),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: Cart.instance.nombre > 0,
                label: Text('${Cart.instance.nombre}'),
                child: const Icon(Icons.shopping_cart),
              ),
              label: 'Panier',
            ),
            const NavigationDestination(
                icon: Icon(Icons.receipt_long), label: 'Commandes'),
            const NavigationDestination(
                icon: Icon(Icons.person), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}
