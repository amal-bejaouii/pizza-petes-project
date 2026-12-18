import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';

class PanierTab extends StatefulWidget {
  const PanierTab({super.key});

  @override
  State<PanierTab> createState() => _PanierTabState();
}

class _PanierTabState extends State<PanierTab> {
  String _mode = 'LIVRAISON';
  final _adresse = TextEditingController();
  bool _envoi = false;

  Future<void> _valider() async {
    final cart = Cart.instance;
    if (cart.items.isEmpty) return;

    if (_mode == 'LIVRAISON' && _adresse.text.trim().isEmpty) {
      toast(context, "Veuillez saisir l'adresse de livraison");
      return;
    }

    setState(() => _envoi = true);
    try {
      final r = await ApiClient.post('/commandes', {
        'panier': [for (final i in cart.items) i.toJson()],
        'modeReception': _mode,
        'adresseLivraison': _mode == 'LIVRAISON' ? _adresse.text.trim() : null,
      });

      if (!mounted) return;

      if (ApiClient.ok(r)) {
        final d = ApiClient.decode(r);
        cart.vider();
        _adresse.clear();
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Commande confirmée ✅'),
            content: Text(
                'Commande n°${d['commandeId']}\nTotal : ${dt(nombre(d['total']))}'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('OK')),
            ],
          ),
        );
      } else {
        toast(context, ApiClient.erreur(r));
      }
    } catch (e) {
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
    if (mounted) setState(() => _envoi = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Cart.instance,
      builder: (context, _) {
        final cart = Cart.instance;

        if (cart.items.isEmpty) {
          return const Center(child: Text('Votre panier est vide'));
        }

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            for (final i in cart.items)
              Card(
                child: ListTile(
                  title: Text(i.nom),
                  subtitle: Text(
                      '${i.taille} · ${i.pate}${i.garnitures.isEmpty ? '' : '\n+ ${i.garnitures.join(', ')}'}\n${dt(i.prixUnitaire)}'),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => cart.changerQuantite(i, -1)),
                      Text('${i.quantite}'),
                      IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => cart.changerQuantite(i, 1)),
                      IconButton(
                          icon: const Icon(Icons.delete, color: rouge),
                          onPressed: () => cart.retirer(i)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const Text('Mode de réception',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'LIVRAISON', label: Text('Livraison')),
                ButtonSegment(value: 'RETRAIT', label: Text('Retrait sur place')),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            if (_mode == 'LIVRAISON')
              TextField(
                controller: _adresse,
                decoration:
                    const InputDecoration(labelText: 'Adresse de livraison'),
              ),
            const SizedBox(height: 16),
            Text('Total : ${dt(cart.total)}',
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: rouge)),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _envoi ? null : _valider,
              child: Text(_envoi ? '...' : 'Valider la commande'),
            ),
          ],
        );
      },
    );
  }
}
