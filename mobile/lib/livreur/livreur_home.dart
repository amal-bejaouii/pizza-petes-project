import 'package:flutter/material.dart';
import '../api_client.dart';
import '../client/profil_tab.dart';
import '../common.dart';
import 'detail_livraison_page.dart';

class LivreurHome extends StatefulWidget {
  const LivreurHome({super.key});

  @override
  State<LivreurHome> createState() => _LivreurHomeState();
}

class _LivreurHomeState extends State<LivreurHome> {
  List<dynamic> _missions = [];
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
      final r = await ApiClient.get('/livreur/commandes');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _missions = ApiClient.decode(r) as List;
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  @override
  Widget build(BuildContext context) {
    final u = Session.user ?? {};
    return Scaffold(
      appBar: AppBar(
        title: Text('Mes missions - ${u['prenom'] ?? ''}'),
        actions: [
          IconButton(onPressed: _charger, icon: const Icon(Icons.refresh)),
          IconButton(
              onPressed: () => deconnecter(context),
              icon: const Icon(Icons.logout)),
        ],
      ),
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        child: _missions.isEmpty
            ? const Center(child: Text('Aucune mission attribuée'))
            : RefreshIndicator(
                onRefresh: _charger,
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final m in _missions)
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.delivery_dining, color: rouge),
                          title: Text(
                              'Commande n°${m['id']} · ${dt(nombre(m['total']))}'),
                          subtitle: Text(
                              '${m['nombrePizzas']} pizza(s) · ${dateCourte(m['date'])}\n${libStatut('${m['statut']}')}'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) =>
                                    DetailLivraisonPage(id: m['id'] as int)));
                            _charger();
                          },
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
