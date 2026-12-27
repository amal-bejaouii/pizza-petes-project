import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api_client.dart';
import '../common.dart';

class DetailLivraisonPage extends StatefulWidget {
  final int id;
  const DetailLivraisonPage({super.key, required this.id});

  @override
  State<DetailLivraisonPage> createState() => _DetailLivraisonPageState();
}

class _DetailLivraisonPageState extends State<DetailLivraisonPage> {
  Map<String, dynamic>? _c;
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
      final r = await ApiClient.get('/livreur/commandes/${widget.id}');
      if (!mounted) return;
      if (ApiClient.ok(r)) {
        _c = Map<String, dynamic>.from(ApiClient.decode(r));
      } else {
        _erreur = ApiClient.erreur(r);
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  Future<void> _changerEtat(String etat) async {
    final r = await ApiClient.put('/livreur/commandes/${widget.id}/etat', {'etat': etat});
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'État mis à jour' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  // Bonus : appeler le client ou ouvrir l'itinéraire dans Google Maps
  Future<void> _ouvrir(Uri lien) async {
    try {
      final ok = await launchUrl(lien, mode: LaunchMode.externalApplication);
      if (!ok && mounted) toast(context, "Impossible d'ouvrir ce lien");
    } catch (_) {
      if (mounted) toast(context, "Impossible d'ouvrir ce lien");
    }
  }

  // US22 : le livreur prend la livraison en charge avant de partir
  Future<void> _prendreEnCharge() async {
    final r = await ApiClient.put('/livreur/commandes/${widget.id}/prise-en-charge');
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Livraison prise en charge' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  Future<void> _confirmer() async {
    final r = await ApiClient.put('/livreur/commandes/${widget.id}/livree');
    if (!mounted) return;
    toast(context, ApiClient.ok(r) ? 'Livraison confirmée' : ApiClient.erreur(r));
    if (ApiClient.ok(r)) _charger();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      appBar: AppBar(title: Text('Livraison n°${widget.id}')),
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        child: c == null
            ? const SizedBox()
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.person),
                      title: Text('${c['client']?['prenom']} ${c['client']?['nom']}'),
                      subtitle: Text('${c['client']?['telephone']}'),
                      trailing: '${c['client']?['telephone'] ?? ''}'.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Appeler le client',
                              icon: const Icon(Icons.call, color: Colors.green),
                              onPressed: () => _ouvrir(Uri(
                                  scheme: 'tel',
                                  path: '${c['client']?['telephone']}')),
                            ),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.location_on),
                      title: Text('${c['adresseLivraison'] ?? ''}'),
                    ),
                  ),
                  // Bonus : boutons Appeler et Itinéraire
                  Row(
                    children: [
                      if ('${c['client']?['telephone'] ?? ''}'.isNotEmpty)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _ouvrir(Uri(
                                scheme: 'tel',
                                path: '${c['client']?['telephone']}')),
                            icon: const Icon(Icons.call),
                            label: const Text('Appeler'),
                          ),
                        ),
                      if ('${c['client']?['telephone'] ?? ''}'.isNotEmpty &&
                          '${c['adresseLivraison'] ?? ''}'.isNotEmpty)
                        const SizedBox(width: 8),
                      if ('${c['adresseLivraison'] ?? ''}'.isNotEmpty)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _ouvrir(Uri.https(
                                'www.google.com', '/maps/dir/', {
                              'api': '1',
                              'travelmode': 'driving',
                              'destination': '${c['adresseLivraison']}',
                            })),
                            icon: const Icon(Icons.directions),
                            label: const Text('Itinéraire'),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total : ${dt(nombre(c['total']))}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('Statut : ${libStatut('${c['statut']}')}'),
                          if (c['etatLivraison'] != null)
                            Text(
                                'État : ${etatsLivraison['${c['etatLivraison']}'] ?? c['etatLivraison']}'),
                          if (c['dateLivraison'] != null)
                            Text('Livrée le ${dateCourte(c['dateLivraison'])}'),
                          const Divider(),
                          for (final a in (c['articles'] as List? ?? []))
                            Text(
                                '${a['quantite']} x ${a['pizzaNom']} (${a['taille']}, ${a['pate']})'),
                        ],
                      ),
                    ),
                  ),
                  // Avant le départ : bouton « Prendre en charge »
                  if (c['statut'] == 'Confirmee' ||
                      c['statut'] == 'En preparation' ||
                      c['statut'] == 'Prete') ...[
                    const SizedBox(height: 8),
                    const Text(
                        'Prenez la livraison en charge au moment de partir avec la commande.'),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: _prendreEnCharge,
                      icon: const Icon(Icons.delivery_dining),
                      label: const Text('Prendre en charge'),
                    ),
                  ],
                  // Pendant la livraison : état et confirmation
                  if (c['statut'] == 'En livraison') ...[
                    const SizedBox(height: 8),
                    const Text("Mettre à jour l'état",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final e in etatsLivraison.entries)
                          ActionChip(
                            label: Text(e.value),
                            onPressed: () => _changerEtat(e.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _confirmer,
                      icon: const Icon(Icons.check),
                      label: const Text('Confirmer la livraison'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
