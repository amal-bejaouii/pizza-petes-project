import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';

const _or = Color(0xFFF8D38B);
const _rougeWeb = Color(0xFFBE1E2D);
const _bordure = Color(0x55F8D38B);

class PanierTab extends StatefulWidget {
  const PanierTab({super.key});

  @override
  State<PanierTab> createState() => _PanierTabState();
}

class _PanierTabState extends State<PanierTab> {
  String _mode = 'LIVRAISON';
  final _adresse = TextEditingController();
  bool _envoi = false;

  @override
  void dispose() {
    _adresse.dispose();
    super.dispose();
  }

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

  BoxDecoration _cadre([Color fond = const Color(0xFF3A1417)]) => BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _bordure),
      );

  Widget _boutonQte(String signe, VoidCallback action) => SizedBox(
        width: 36,
        height: 36,
        child: FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: _rougeWeb,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
          ),
          child: Text(signe, style: const TextStyle(fontSize: 20)),
        ),
      );

  Widget _choix(String valeur, String texte) {
    final actif = _mode == valeur;
    return InkWell(
      onTap: () => setState(() => _mode = valeur),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _cadre(actif ? const Color(0xFF5A2327) : Colors.transparent),
        child: Row(
          children: [
            Icon(
              actif ? Icons.radio_button_checked : Icons.radio_button_off,
              color: actif ? _or : Colors.white,
            ),
            const SizedBox(width: 10),
            Text(texte,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3A0A10), Color(0xFF220507)],
        ),
      ),
      child: ListenableBuilder(
        listenable: Cart.instance,
        builder: (context, _) {
          final cart = Cart.instance;

          if (cart.items.isEmpty) {
            return const Center(
              child: Text('Votre panier est vide',
                  style: TextStyle(color: Colors.white, fontSize: 18)),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Validation de la commande',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: _or)),
              const SizedBox(height: 6),
              const Text('Récapitulatif de votre commande',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 16)),
              const SizedBox(height: 16),
              for (final i in cart.items)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: _cadre(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(i.nom,
                                style: const TextStyle(
                                    color: _or,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close,
                                color: Colors.redAccent),
                            onPressed: () => cart.retirer(i),
                          ),
                        ],
                      ),
                      Text(
                        'Taille : ${i.taille}\nPâte : ${i.pate}\n'
                        'Garnitures : ${i.garnitures.isEmpty ? 'Aucune' : i.garnitures.join(', ')}\n'
                        'Prix : ${dt(i.prixUnitaire)}',
                        style: const TextStyle(
                            color: Colors.white70, height: 1.5),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _boutonQte('−', () => cart.changerQuantite(i, -1)),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            child: Text('${i.quantite}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 18)),
                          ),
                          _boutonQte('+', () => cart.changerQuantite(i, 1)),
                          const Spacer(),
                          Text(dt(i.prixUnitaire * i.quantite),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: _cadre(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Mode de réception',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: _or,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _choix('LIVRAISON', 'Livraison à domicile'),
                    const SizedBox(height: 10),
                    _choix('RETRAIT', 'Retrait sur place'),
                    if (_mode == 'LIVRAISON') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _adresse,
                        style: const TextStyle(color: Colors.black87),
                        decoration: InputDecoration(
                          hintText: 'Adresse de livraison',
                          filled: true,
                          fillColor: const Color(0xFFFFF8F6),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: _cadre(const Color(0xFF4A2220)),
                child: Text('Montant total : ${dt(cart.total)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: _or,
                        fontSize: 21,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _envoi ? null : _valider,
                style: FilledButton.styleFrom(
                  backgroundColor: _rougeWeb,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(_envoi ? '...' : 'Valider ma commande'),
              ),
            ],
          );
        },
      ),
    );
  }
}