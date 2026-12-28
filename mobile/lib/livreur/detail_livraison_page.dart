// Fichier : livreur/detail_livraison_page.dart
// Détail d'une mission sur mobile : client et adresse (US21), prise en charge (US22),
// état (US23), confirmation (US24) et, en bonus, Appeler et Itinéraire.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// url_launcher : ouvre le téléphone ou une carte
import 'package:url_launcher/url_launcher.dart';
// Appels à l'API Spring Boot
import '../api_client.dart';
// Outils communs (couleurs, Session, toast...)
import '../common.dart';

// Page avec état
class DetailLivraisonPage extends StatefulWidget {
  // Numéro de la commande
  final int id;
  // Constructeur : le numéro est obligatoire
  const DetailLivraisonPage({super.key, required this.id});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<DetailLivraisonPage> createState() => _DetailLivraisonPageState();
}

// Objet qui garde l'état de la page
class _DetailLivraisonPageState extends State<DetailLivraisonPage> {
  // La commande (null avant le chargement)
  Map<String, dynamic>? _c;
  // Vrai pendant le chargement
  bool _chargement = true;
  // Message d'erreur
  String? _erreur;

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée une fois à l'ouverture de la page
  void initState() {
    // Appelle la version parente
    super.initState();
    // Charge la mission dès l'ouverture
    _charger();
  }

  // Charge le détail
  Future<void> _charger() async {
    // Met à jour l'affichage :
    setState(() {
      // chargement en cours
      _chargement = true;
      // pas d'erreur
      _erreur = null;
    });
    // try : gestion des erreurs
    try {
      // GET /api/livreur/commandes/{id}
      final r = await ApiClient.get('/livreur/commandes/${widget.id}');
      // Page fermée : on arrête
      if (!mounted) return;
      // Réussite...
      if (ApiClient.ok(r)) {
        // ... garde la commande
        _c = Map<String, dynamic>.from(ApiClient.decode(r));
      // Sinon...
      } else {
        // ... message d'erreur (404 si elle n'est pas à lui)
        _erreur = ApiClient.erreur(r);
      }
    // Serveur injoignable...
    } catch (e) {
      // ... message
      _erreur = 'Impossible de contacter le serveur';
    }
    // Fin du chargement
    if (mounted) setState(() => _chargement = false);
  }

  // Envoie un nouvel état
  Future<void> _changerEtat(String etat) async {
    // PUT /api/livreur/commandes/{id}/etat avec l'état choisi
    final r = await ApiClient.put('/livreur/commandes/${widget.id}/etat', {'etat': etat});
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur
    toast(context, ApiClient.ok(r) ? 'État mis à jour' : ApiClient.erreur(r));
    // Réussite : recharge le détail
    if (ApiClient.ok(r)) _charger();
  }

  // Bonus : appeler le client ou ouvrir l'itinéraire dans Google Maps
  // Ouvre un lien (téléphone ou carte)
  Future<void> _ouvrir(Uri lien) async {
    // try : gestion des erreurs
    try {
      // Ouvre le lien dans l'application du téléphone (appel, Google Maps)
      final ok = await launchUrl(lien, mode: LaunchMode.externalApplication);
      // Échec : message
      if (!ok && mounted) toast(context, "Impossible d'ouvrir ce lien");
    // Erreur...
    } catch (_) {
      // ... message
      if (mounted) toast(context, "Impossible d'ouvrir ce lien");
    }
  }

  // US22 : le livreur prend la livraison en charge avant de partir
  // Prise en charge
  Future<void> _prendreEnCharge() async {
    // PUT /api/livreur/commandes/{id}/prise-en-charge
    final r = await ApiClient.put('/livreur/commandes/${widget.id}/prise-en-charge');
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur (409 si refusée)
    toast(context, ApiClient.ok(r) ? 'Livraison prise en charge' : ApiClient.erreur(r));
    // Réussite : recharge le détail
    if (ApiClient.ok(r)) _charger();
  }

  // Confirmation de la livraison
  Future<void> _confirmer() async {
    // PUT /api/livreur/commandes/{id}/livree
    final r = await ApiClient.put('/livreur/commandes/${widget.id}/livree');
    // Page fermée : on arrête
    if (!mounted) return;
    // Message de succès ou d'erreur
    toast(context, ApiClient.ok(r) ? 'Livraison confirmée' : ApiClient.erreur(r));
    // Réussite : recharge le détail
    if (ApiClient.ok(r)) _charger();
  }

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // La commande chargée
    final c = _c;
    // Structure de la page
    return Scaffold(
      // Titre avec le numéro
      appBar: AppBar(title: Text('Livraison n°${widget.id}')),
      // Contenu de la page
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        recharger: _charger,
        // Pas de commande...
        child: c == null
            // ... rien
            ? const SizedBox()
            // ... sinon la liste
            : ListView(
                // Marge intérieure
                padding: const EdgeInsets.all(16),
                // Liste des éléments enfants
                children: [
                  // Carte du client
                  Card(
                    // Ligne de liste (titre, sous-titre...)
                    child: ListTile(
                      // Élément à gauche
                      leading: const Icon(Icons.person),
                      // Prénom et nom du client
                      title: Text('${c['client']?['prenom']} ${c['client']?['nom']}'),
                      // Téléphone
                      subtitle: Text('${c['client']?['telephone']}'),
                      // Pas de téléphone...
                      trailing: '${c['client']?['telephone'] ?? ''}'.isEmpty
                          // ... pas de bouton
                          ? null
                          // ... sinon bouton d'appel
                          : IconButton(
                              // Info-bulle
                              tooltip: 'Appeler le client',
                              // Icône
                              icon: const Icon(Icons.call, color: Colors.green),
                              // Au clic : lien tel: pour appeler
                              onPressed: () => _ouvrir(Uri(
                                  // type de lien téléphone
                                  scheme: 'tel',
                                  // numéro
                                  path: '${c['client']?['telephone']}')),
                            ),
                    ),
                  ),
                  // Carte de l'adresse
                  Card(
                    // Ligne de liste (titre, sous-titre...)
                    child: ListTile(
                      // Élément à gauche
                      leading: const Icon(Icons.location_on),
                      // Adresse de livraison
                      title: Text('${c['adresseLivraison'] ?? ''}'),
                    ),
                  ),
                  // Bonus : boutons Appeler et Itinéraire
                  // Ligne des boutons
                  Row(
                    // Liste des éléments enfants
                    children: [
                      // S'il y a un téléphone :
                      if ('${c['client']?['telephone'] ?? ''}'.isNotEmpty)
                        // bouton Appeler...
                        Expanded(
                          // Bouton à contour
                          child: OutlinedButton.icon(
                            // ... lien tel:
                            onPressed: () => _ouvrir(Uri(
                                // type de lien
                                scheme: 'tel',
                                // numéro
                                path: '${c['client']?['telephone']}')),
                            // Icône
                            icon: const Icon(Icons.call),
                            // Texte affiché
                            label: const Text('Appeler'),
                          ),
                        ),
                      // S'il y a un téléphone et une adresse...
                      if ('${c['client']?['telephone'] ?? ''}'.isNotEmpty &&
                          '${c['adresseLivraison'] ?? ''}'.isNotEmpty)
                        // ... espace entre les deux boutons
                        const SizedBox(width: 8),
                      // S'il y a une adresse :
                      if ('${c['adresseLivraison'] ?? ''}'.isNotEmpty)
                        // bouton Itinéraire...
                        Expanded(
                          // Bouton plein
                          child: FilledButton.icon(
                            // ... lien Google Maps https...
                            onPressed: () => _ouvrir(Uri.https(
                                // ... vers le site et le chemin de l'itinéraire...
                                'www.google.com', '/maps/dir/', {
                              // paramètre api
                              'api': '1',
                              // trajet en voiture
                              'travelmode': 'driving',
                              // destination = adresse du client
                              'destination': '${c['adresseLivraison']}',
                            })),
                            // Icône
                            icon: const Icon(Icons.directions),
                            // Texte affiché
                            label: const Text('Itinéraire'),
                          ),
                        ),
                    ],
                  ),
                  // Espace vertical
                  const SizedBox(height: 8),
                  // Carte de la commande
                  Card(
                    // Ajoute une marge autour
                    child: Padding(
                      // Marge intérieure
                      padding: const EdgeInsets.all(12),
                      // Éléments en colonne
                      child: Column(
                        // Alignement perpendiculaire des éléments
                        crossAxisAlignment: CrossAxisAlignment.start,
                        // Liste des éléments enfants
                        children: [
                          // Total à encaisser
                          Text('Total : ${dt(nombre(c['total']))}',
                              // Style
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          // Statut
                          Text('Statut : ${libStatut('${c['statut']}')}'),
                          // État du livreur s'il existe
                          if (c['etatLivraison'] != null)
                            // Texte affiché
                            Text(
                                'État : ${etatsLivraison['${c['etatLivraison']}'] ?? c['etatLivraison']}'),
                          // Date de livraison si livrée
                          if (c['dateLivraison'] != null)
                            // Texte affiché
                            Text('Livrée le ${dateCourte(c['dateLivraison'])}'),
                          // Séparateur
                          const Divider(),
                          // Une ligne par pizza
                          for (final a in (c['articles'] as List? ?? []))
                            // quantité, nom, taille et pâte
                            Text(
                                '${a['quantite']} x ${a['pizzaNom']} (${a['taille']}, ${a['pate']})'),
                        ],
                      ),
                    ),
                  ),
                  // Avant le départ : bouton « Prendre en charge »
                  // Si la commande n'est pas encore partie :
                  if (c['statut'] == 'Confirmee' ||
                      c['statut'] == 'En preparation' ||
                      // Ajoute ces éléments seulement si la condition est vraie
                      c['statut'] == 'Prete') ...[
                    // Espace vertical
                    const SizedBox(height: 8),
                    // conseil au livreur
                    const Text(
                        'Prenez la livraison en charge au moment de partir avec la commande.'),
                    // Espace vertical
                    const SizedBox(height: 8),
                    // bouton Prendre en charge
                    FilledButton.icon(
                      // appelle _prendreEnCharge
                      onPressed: _prendreEnCharge,
                      // Icône
                      icon: const Icon(Icons.delivery_dining),
                      // Texte affiché
                      label: const Text('Prendre en charge'),
                    ),
                  ],
                  // Pendant la livraison : état et confirmation
                  // Si la livraison est en cours :
                  if (c['statut'] == 'En livraison') ...[
                    // Espace vertical
                    const SizedBox(height: 8),
                    // titre
                    const Text("Mettre à jour l'état",
                        // Style
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    // pastilles des états
                    Wrap(
                      // Espace entre les éléments
                      spacing: 8,
                      // Liste des éléments enfants
                      children: [
                        // une pastille par état
                        for (final e in etatsLivraison.entries)
                          // pastille cliquable
                          ActionChip(
                            // texte de l'état
                            label: Text(e.value),
                            // envoie cet état
                            onPressed: () => _changerEtat(e.key),
                          ),
                      ],
                    ),
                    // Espace vertical
                    const SizedBox(height: 16),
                    // bouton de confirmation...
                    FilledButton.icon(
                      // ... appelle _confirmer
                      onPressed: _confirmer,
                      // Icône
                      icon: const Icon(Icons.check),
                      // Texte affiché
                      label: const Text('Confirmer la livraison'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
