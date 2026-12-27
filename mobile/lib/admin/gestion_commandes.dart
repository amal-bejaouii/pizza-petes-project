import 'package:flutter/material.dart';
import '../api_client.dart';
import '../common.dart';

// US29 (gérer les commandes) et US30 (affecter aux livreurs)
class GestionCommandes extends StatefulWidget {
  const GestionCommandes({super.key});

  @override
  State<GestionCommandes> createState() => _GestionCommandesState();
}

class _GestionCommandesState extends State<GestionCommandes> {
  List<dynamic> _commandes = [];
  List<dynamic> _livreurs = [];
  bool _chargement = true;
  String? _erreur;
  String _filtre = 'EN_COURS';

  static const _terminees = ['Livree', 'Recuperee', 'Annulee'];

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
      final r = await ApiClient.get('/admin/commandes');
      final rl = await ApiClient.get('/admin/livreurs');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _commandes = ApiClient.decode(r) as List;
        if (ApiClient.ok(rl)) _livreurs = ApiClient.decode(rl) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  List<dynamic> get _filtrees {
    return _commandes.where((c) {
      final termine = _terminees.contains('${c['statut']}');
      if (_filtre == 'EN_COURS') return !termine;
      if (_filtre == 'A_AFFECTER') {
        return !termine &&
            c['modeReception'] == 'LIVRAISON' &&
            c['livreurId'] == null;
      }
      if (_filtre == 'TERMINEES') return termine;
      return true;
    }).toList();
  }

  Future<void> _changerStatut(int id, String statut) async {
    final r = await ApiClient.put('/admin/commandes/$id/statut', {'statut': statut});
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Statut mis à jour' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  Future<void> _affecter(int id, int? livreurId) async {
    final r = await ApiClient.put('/admin/commandes/$id/livreur', {'livreurId': livreurId});
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Affectation enregistrée' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  Future<void> _ouvrir(Map c) async {
    Map<String, dynamic>? detail;
    try {
      final r = await ApiClient.get('/admin/commandes/${c['id']}');
      if (ApiClient.ok(r)) detail = Map<String, dynamic>.from(ApiClient.decode(r));
    } catch (_) {}
    if (!mounted) return;

    final etapes = [
      ...((c['etapes'] as List?) ?? []).map((e) => '$e'),
      'Annulee',
    ];
    final termine = _terminees.contains('${c['statut']}');
    final livraison = c['modeReception'] == 'LIVRAISON';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Commande n°${c['id']}',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Client : ${c['client']} (${c['clientTelephone'] ?? ''})'),
                Text('Date : ${dateCourte(c['date'])}'),
                Text(livraison
                    ? 'Livraison : ${c['adresseLivraison'] ?? ''}'
                    : 'Retrait sur place'),
                Text('Total : ${dt(nombre(c['total']))}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                for (final a in (detail?['articles'] as List? ?? []))
                  Text('${a['quantite']} x ${a['pizzaNom']} '
                      '(${a['taille'] ?? ''}, ${a['pate'] ?? ''})'
                      '${(a['garnitures'] ?? '').toString().isEmpty ? '' : ' + ${a['garnitures']}'}'),
                const Divider(),
                if (termine)
                  Text('Statut : ${libStatut('${c['statut']}')} (terminée)')
                else ...[
                  const Text('Statut',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final s in etapes)
                        ChoiceChip(
                          label: Text(libStatut(s)),
                          selected: s == c['statut'],
                          onSelected: (_) {
                            Navigator.of(ctx).pop();
                            _changerStatut(c['id'] as int, s);
                          },
                        ),
                    ],
                  ),
                  if (livraison) ...[
                    const SizedBox(height: 12),
                    const Text('Livreur',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    DropdownButton<int?>(
                      isExpanded: true,
                      value: _livreurs.any((l) => l['id'] == c['livreurId'])
                          ? c['livreurId'] as int?
                          : null,
                      hint: const Text('Choisir un livreur'),
                      items: [
                        const DropdownMenuItem<int?>(
                            value: null, child: Text('Aucun livreur')),
                        for (final l in _livreurs)
                          DropdownMenuItem<int?>(
                            value: l['id'] as int,
                            child: Text('${l['prenom']} ${l['nom']} '
                                '(${l['livraisons_en_cours']} en cours)'),
                          ),
                      ],
                      onChanged: (v) {
                        Navigator.of(ctx).pop();
                        _affecter(c['id'] as int, v);
                      },
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liste = _filtrees;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des commandes'),
        actions: [
          IconButton(onPressed: _charger, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                for (final f in const [
                  ['EN_COURS', 'En cours'],
                  ['A_AFFECTER', 'À affecter'],
                  ['TERMINEES', 'Terminées'],
                  ['TOUTES', 'Toutes'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f[1]),
                      selected: _filtre == f[0],
                      onSelected: (_) => setState(() => _filtre = f[0]),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Etat(
              chargement: _chargement,
              erreur: _erreur,
              recharger: _charger,
              child: liste.isEmpty
                  ? const Center(child: Text('Aucune commande'))
                  : RefreshIndicator(
                      onRefresh: _charger,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: liste.length,
                        itemBuilder: (_, i) {
                          final c = liste[i];
                          final livraison = c['modeReception'] == 'LIVRAISON';
                          return Card(
                            child: ListTile(
                              leading: Icon(
                                livraison
                                    ? Icons.delivery_dining
                                    : Icons.storefront,
                                color: rouge,
                              ),
                              title: Text(
                                  'N°${c['id']} - ${c['client']}  •  ${dt(nombre(c['total']))}'),
                              subtitle: Text(
                                '${dateCourte(c['date'])}\n'
                                '${libStatut('${c['statut']}')}'
                                '${livraison ? '  •  Livreur : ${c['livreur'] ?? 'non affecté'}' : '  •  Retrait'}',
                              ),
                              isThreeLine: true,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _ouvrir(c),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
