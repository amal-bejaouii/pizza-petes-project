import 'package:flutter/material.dart';
import '../api_client.dart';
import '../common.dart';

// US31 : statistiques de la pizzeria
class StatistiquesPage extends StatefulWidget {
  const StatistiquesPage({super.key});

  @override
  State<StatistiquesPage> createState() => _StatistiquesPageState();
}

class _StatistiquesPageState extends State<StatistiquesPage> {
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _avis;
  bool _chargement = true;
  String? _erreur;
  String _jours = '7';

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
      final r = await ApiClient.get('/admin/statistiques?jours=$_jours');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _stats = Map<String, dynamic>.from(ApiClient.decode(r));
        final ra = await ApiClient.get('/admin/avis');
        if (ApiClient.ok(ra)) {
          _avis = Map<String, dynamic>.from(ApiClient.decode(ra));
        }
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  Widget _tuile(String titre, String valeur, IconData icone) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icone, color: rouge),
            const SizedBox(height: 6),
            Text(valeur,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(titre, style: const TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    final resume = Map<String, dynamic>.from(s?['resume'] ?? {});
    final top = (s?['topPizzas'] as List?) ?? [];
    final jours = (s?['ventesParJour'] as List?) ?? [];
    final maxVentes = jours.fold<double>(
        0, (m, j) => nombre(j['ventes']) > m ? nombre(j['ventes']) : m);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistiques')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '7', label: Text('7 jours')),
                ButtonSegment(value: '30', label: Text('30 jours')),
                ButtonSegment(value: '0', label: Text('Tout')),
              ],
              selected: {_jours},
              onSelectionChanged: (v) {
                setState(() => _jours = v.first);
                _charger();
              },
            ),
          ),
          Expanded(
            child: Etat(
              chargement: _chargement,
              erreur: _erreur,
              recharger: _charger,
              child: ListView(
                padding: const EdgeInsets.all(8),
                children: [
                  // T58 : ventes et nombre de commandes
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.6,
                    children: [
                      _tuile('Ventes', dt(nombre(resume['ventes'])),
                          Icons.payments),
                      _tuile('Commandes', '${resume['commandes'] ?? 0}',
                          Icons.receipt_long),
                      _tuile('Panier moyen',
                          dt(nombre(resume['panier_moyen'])), Icons.shopping_cart),
                      _tuile('Terminées', '${resume['terminees'] ?? 0}',
                          Icons.check_circle),
                      _tuile('Livraisons', '${resume['livraisons'] ?? 0}',
                          Icons.delivery_dining),
                      _tuile('Retraits', '${resume['retraits'] ?? 0}',
                          Icons.storefront),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // T59 : pizzas les plus commandées
                  const Text('Pizzas les plus commandées',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  if (top.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('Aucune vente sur cette période'),
                    ),
                  for (var i = 0; i < top.length; i++)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: rouge,
                        child: Text('${i + 1}',
                            style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text('${top[i]['nom']}'),
                      subtitle: Text('${top[i]['quantite']} vendue(s)'),
                      trailing: Text(dt(nombre(top[i]['ventes']))),
                    ),
                  const SizedBox(height: 12),

                  // Bonus : avis des clients
                  if (_avis != null) ...[
                    const Text('Avis des clients',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    if (nombre(_avis!['nombre']) == 0)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text('Aucun avis pour le moment'),
                      )
                    else ...[
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.star,
                            color: Color(0xFFD4A84B), size: 32),
                        title: Text(
                            '${nombre(_avis!['moyenne']).toStringAsFixed(1)} / 5',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        subtitle: Text('${_avis!['nombre']} avis'),
                      ),
                      for (final a in (_avis!['avis'] as List? ?? []))
                        ListTile(
                          dense: true,
                          title: Text(
                              '${'★' * (a['note'] as int)}${'☆' * (5 - (a['note'] as int))}  ${a['client']}'),
                          subtitle: Text(
                              'Commande n°${a['commandeId']}'
                              '${'${a['commentaire'] ?? ''}'.isEmpty ? '' : '\n« ${a['commentaire']} »'}'),
                        ),
                    ],
                    const SizedBox(height: 12),
                  ],

                  // T60 : ventes par jour
                  const Text('Ventes par jour',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  for (final j in jours)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 48,
                            child: Text(
                              '${j['jour']}'.length >= 10
                                  ? '${'${j['jour']}'.substring(8, 10)}/${'${j['jour']}'.substring(5, 7)}'
                                  : '${j['jour']}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: maxVentes == 0
                                  ? 0
                                  : nombre(j['ventes']) / maxVentes,
                              minHeight: 10,
                              color: rouge,
                              backgroundColor: Colors.black12,
                            ),
                          ),
                          SizedBox(
                            width: 90,
                            child: Text(dt(nombre(j['ventes'])),
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
