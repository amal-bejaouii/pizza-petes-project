import 'dart:async';
import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';

class CommandesTab extends StatelessWidget {
  const CommandesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(tabs: [Tab(text: 'Suivi'), Tab(text: 'Historique')]),
          Expanded(
            child: TabBarView(children: [SuiviView(), HistoriqueView()]),
          ),
        ],
      ),
    );
  }
}

// ---------------- Suivi (actualise toutes les 5 secondes) ----------------
class SuiviView extends StatefulWidget {
  const SuiviView({super.key});

  @override
  State<SuiviView> createState() => _SuiviViewState();
}

class _SuiviViewState extends State<SuiviView> {
  List<dynamic> _commandes = [];
  bool _chargement = true;
  String? _erreur;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _charger();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _charger(false));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _charger([bool afficher = true]) async {
    if (afficher) setState(() => _chargement = true);
    try {
      final r = await ApiClient.get('/commandes/suivi');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _commandes = ApiClient.decode(r) as List;
        _erreur = null;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = "Impossible d'actualiser";
    }
    if (mounted) setState(() => _chargement = false);
  }

  @override
  Widget build(BuildContext context) {
    return Etat(
      chargement: _chargement,
      erreur: _erreur,
      recharger: _charger,
      child: _commandes.isEmpty
          ? const Center(child: Text('Aucune commande'))
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [for (final c in _commandes) _carteSuivi(c)],
            ),
    );
  }

  Widget _carteSuivi(dynamic c) {
    final etapes = (c['etapes'] as List?)?.cast<String>() ?? <String>[];
    final index = etapes.indexOf('${c['statut']}');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Commande n°${c['id']} · ${dt(nombre(c['total']))}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${c['modeReception']} · ${dateCourte(c['date'])}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (var i = 0; i < etapes.length; i++)
                  Chip(
                    label: Text(libStatut(etapes[i])),
                    backgroundColor:
                        i <= index ? rouge : Colors.grey.shade200,
                    labelStyle: TextStyle(
                        color: i <= index ? Colors.white : Colors.black87),
                  ),
              ],
            ),
            if (c['etatLivraison'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    'Livreur : ${etatsLivraison['${c['etatLivraison']}'] ?? c['etatLivraison']}'),
              ),
            if (c['dateLivraison'] != null)
              Text('Livrée le ${dateCourte(c['dateLivraison'])}'),
          ],
        ),
      ),
    );
  }
}

// ---------------- Historique + recommander ----------------
class HistoriqueView extends StatefulWidget {
  const HistoriqueView({super.key});

  @override
  State<HistoriqueView> createState() => _HistoriqueViewState();
}

class _HistoriqueViewState extends State<HistoriqueView> {
  List<dynamic> _commandes = [];
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final r = await ApiClient.get('/commandes/mes-commandes');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _commandes = ApiClient.decode(r) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  // US16 : copier les articles dans le panier aux prix actuels
  Future<void> _recommander(dynamic commande) async {
    try {
      final rp = await ApiClient.get('/pizzas');
      final rt = await ApiClient.get('/tailles');
      final rg = await ApiClient.get('/garnitures');
      if (!mounted) return;
      if (!ApiClient.ok(rp) || !ApiClient.ok(rt) || !ApiClient.ok(rg)) {
        toast(context, 'Impossible de vérifier la disponibilité');
        return;
      }

      final pizzas = ApiClient.decode(rp) as List;
      final tailles = ApiClient.decode(rt) as List;
      final garnitures = ApiClient.decode(rg) as List;

      var ajoutes = 0;
      var retires = 0;

      for (final d in commande['details'] as List) {
        final pizza = pizzas.where((p) => p['id'] == d['pizzaId']);
        final taille = tailles.where((t) => t['nom'] == d['taille']);
        final noms = '${d['garnitures'] ?? ''}'
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        final prixG = <double>[];
        var dispo = pizza.isNotEmpty && taille.isNotEmpty;
        for (final n in noms) {
          final g = garnitures.where((g) => g['nom'] == n);
          if (g.isEmpty) {
            dispo = false;
          } else {
            prixG.add(nombre(g.first['prix']));
          }
        }

        if (!dispo) {
          retires++;
          continue;
        }

        Cart.instance.add(CartItem(
          id: d['pizzaId'] as int,
          nom: '${d['pizzaNom']}',
          prixUnitaire: calculPrix(
            base: nombre(pizza.first['prix']),
            supplementTaille: nombre(taille.first['supplement']),
            pate: '${d['pate']}',
            prixGarnitures: prixG.fold(0.0, (s, v) => s + v),
          ),
          taille: '${d['taille']}',
          pate: '${d['pate']}',
          garnitures: noms,
          quantite: d['quantite'] as int,
        ));
        ajoutes++;
      }

      toast(
          context,
          retires == 0
              ? 'Articles ajoutés au panier ($ajoutes)'
              : '$ajoutes article(s) ajouté(s), $retires indisponible(s)');
    } catch (e) {
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Etat(
      chargement: _chargement,
      erreur: _erreur,
      recharger: _charger,
      child: _commandes.isEmpty
          ? const Center(child: Text('Aucune commande'))
          : RefreshIndicator(
              onRefresh: _charger,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  for (final c in _commandes)
                    Card(
                      child: ExpansionTile(
                        title: Text(
                            'Commande n°${c['id']} · ${dt(nombre(c['total']))}'),
                        subtitle: Text(
                            '${dateCourte(c['date'])} · ${libStatut('${c['statut']}')}'),
                        childrenPadding: const EdgeInsets.all(12),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final d in c['details'] as List)
                            Text(
                                '${d['quantite']} x ${d['pizzaNom']} (${d['taille']}, ${d['pate']})'
                                '${'${d['garnitures'] ?? ''}'.isEmpty ? '' : ' + ${d['garnitures']}'}'
                                ' - ${dt(nombre(d['prixUnitaire']))}'),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _recommander(c),
                            icon: const Icon(Icons.replay),
                            label: const Text('Recommander'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
