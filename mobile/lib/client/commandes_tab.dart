import 'dart:async';
import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';

const _or = Color(0xFFF8D38B);
const _bordeaux = Color(0xFF4A0E15);
const _rougeWeb = Color(0xFFB01030);

String _libMode(dynamic mode) {
  if (mode == 'LIVRAISON') return 'Livraison à domicile';
  if (mode == 'RETRAIT') return 'Retrait sur place';
  return 'Mode non précisé';
}

class CommandesTab extends StatelessWidget {
  const CommandesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Material(
            color: Color(0xFF2B050B),
            child: TabBar(
              labelColor: _or,
              unselectedLabelColor: Colors.white70,
              indicatorColor: _or,
              tabs: [Tab(text: 'Suivi'), Tab(text: 'Historique')],
            ),
          ),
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
    return Container(
      color: const Color(0xFFFDF3EB),
      child: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Suivi de mes commandes',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _bordeaux)),
            const SizedBox(height: 16),
            if (_commandes.isEmpty)
              const Text('Aucune commande', textAlign: TextAlign.center),
            for (final c in _commandes) _carteSuivi(c),
          ],
        ),
      ),
    );
  }

  Widget _carteSuivi(dynamic c) {
    final etapes = (c['etapes'] as List?)?.cast<String>() ?? <String>[];
    final index = etapes.indexOf('${c['statut']}');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10)],
      ),
      child: Column(
        children: [
          Text('Commande n° ${c['id']}',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _bordeaux)),
          const SizedBox(height: 4),
          Text(
              '${dateCourte(c['date'])} · ${dt(nombre(c['total']))} · ${_libMode(c['modeReception'])}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54)),
          Text('Statut : ${libStatut('${c['statut']}')}',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < etapes.length; i++)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 5,
                        color: i <= index ? _rougeWeb : Colors.black12,
                      ),
                      const SizedBox(height: 6),
                      Text(libStatut(etapes[i]),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11,
                              color:
                                  i <= index ? Colors.black : Colors.black45,
                              fontWeight: i <= index
                                  ? FontWeight.bold
                                  : FontWeight.normal)),
                    ],
                  ),
                ),
            ],
          ),
          if (c['etatLivraison'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                  'Livreur : ${etatsLivraison['${c['etatLivraison']}'] ?? c['etatLivraison']}',
                  style: const TextStyle(color: Colors.black87)),
            ),
          if (c['dateLivraison'] != null)
            Text('Livrée le ${dateCourte(c['dateLivraison'])}',
                style: const TextStyle(color: Colors.black87)),
        ],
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
  // Bonus : avis déjà donnés, par numéro de commande
  final Map<int, dynamic> _avis = {};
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
        final ra = await ApiClient.get('/avis/mes-avis');
        if (ApiClient.ok(ra)) {
          _avis.clear();
          for (final a in ApiClient.decode(ra) as List) {
            _avis[a['commandeId'] as int] = a;
          }
        }
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  // Bonus : noter une commande livrée ou récupérée (1 à 5 étoiles)
  Future<void> _noter(dynamic c) async {
    var note = 0;
    final commentaire = TextEditingController();

    final valide = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Noter la commande N° ${c['id']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var n = 1; n <= 5; n++)
                    IconButton(
                      onPressed: () => setD(() => note = n),
                      icon: Icon(
                        n <= note ? Icons.star : Icons.star_border,
                        color: const Color(0xFFD4A84B),
                        size: 32,
                      ),
                    ),
                ],
              ),
              TextField(
                controller: commentaire,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Commentaire (facultatif)'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Annuler')),
            FilledButton(
                onPressed: note == 0 ? null : () => Navigator.of(ctx).pop(true),
                child: const Text('Envoyer')),
          ],
        ),
      ),
    );

    if (valide != true || !mounted) return;
    try {
      final r = await ApiClient.post('/commandes/${c['id']}/avis',
          {'note': note, 'commentaire': commentaire.text});
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        setState(() => _avis[c['id'] as int] = ApiClient.decode(r));
        toast(context, 'Merci pour votre avis !');
      } else {
        toast(context, ApiClient.erreur(r));
      }
    } catch (_) {
      if (mounted) toast(context, 'Impossible de contacter le serveur');
    }
  }

  String _etoiles(dynamic note) {
    final n = (note as num).toInt();
    return '${'★' * n}${'☆' * (5 - n)}';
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

  Widget _carte(dynamic c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF3A1417),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x44F8D38B)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Commande N° ${c['id']}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: _or)),
          const SizedBox(height: 8),
          Text(
              'Date : ${dateCourte(c['date'])}\n'
              'Statut : ${libStatut('${c['statut']}')}\n'
              'Mode de réception : ${_libMode(c['modeReception'])}',
              style: const TextStyle(color: Colors.white, height: 1.6)),
          const SizedBox(height: 10),
          const Text('Détails de la commande',
              style: TextStyle(color: _or, fontWeight: FontWeight.bold)),
          for (final d in c['details'] as List)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF4A2024),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                  '${d['pizzaNom']} × ${d['quantite']}\n'
                  'Taille : ${d['taille']}\n'
                  'Pâte : ${d['pate']}\n'
                  'Garnitures : ${'${d['garnitures'] ?? ''}'.isEmpty ? 'Aucune' : d['garnitures']}\n'
                  'Prix unitaire : ${dt(nombre(d['prixUnitaire']))}',
                  style: const TextStyle(color: Colors.white70, height: 1.5)),
            ),
          const SizedBox(height: 12),
          Text('Total : ${dt(nombre(c['total']))}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 19, fontWeight: FontWeight.bold, color: _or)),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => _recommander(c),
            style: FilledButton.styleFrom(
              backgroundColor: _rougeWeb,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Recommander'),
          ),
          // Bonus : avis après livraison
          if (c['statut'] == 'Livree' || c['statut'] == 'Recuperee') ...[
            const SizedBox(height: 10),
            if (_avis.containsKey(c['id']))
              Column(
                children: [
                  Text(_etoiles(_avis[c['id']]['note']),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 24, color: Color(0xFFD4A84B))),
                  if ('${_avis[c['id']]['commentaire'] ?? ''}'.isNotEmpty)
                    Text('« ${_avis[c['id']]['commentaire']} »',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)),
                ],
              )
            else
              OutlinedButton.icon(
                onPressed: () => _noter(c),
                icon: const Icon(Icons.star, color: Color(0xFFD4A84B)),
                label: const Text('Noter cette commande',
                    style: TextStyle(color: _or)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0x44F8D38B)),
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF220507),
      child: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        child: RefreshIndicator(
          onRefresh: _charger,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (_commandes.isEmpty)
                const Text('Aucune commande',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white)),
              for (final c in _commandes) _carte(c),
            ],
          ),
        ),
      ),
    );
  }
}