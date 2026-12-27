import 'package:flutter/material.dart';
import '../api_client.dart';
import '../cart.dart';
import '../common.dart';

class PizzaDetailsPage extends StatefulWidget {
  final Map<String, dynamic> pizza;
  const PizzaDetailsPage({super.key, required this.pizza});

  @override
  State<PizzaDetailsPage> createState() => _PizzaDetailsPageState();
}

class _PizzaDetailsPageState extends State<PizzaDetailsPage> {
  List<dynamic> _tailles = [];
  List<dynamic> _garnitures = [];
  String? _taille;
  String _pate = 'Fine';
  final Set<String> _choisies = {};
  int _quantite = 1;
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final rt = await ApiClient.get('/tailles');
      final rg = await ApiClient.get('/garnitures');
      if (!mounted) return;
      if (!ApiClient.ok(rt) || !ApiClient.ok(rg)) {
        _erreur = 'Impossible de charger les options';
      } else {
        _tailles = ApiClient.decode(rt) as List;
        _garnitures = ApiClient.decode(rg) as List;
        if (_tailles.isNotEmpty) {
          final moyenne = _tailles.where((t) => t['nom'] == 'Moyenne');
          _taille = '${(moyenne.isNotEmpty ? moyenne.first : _tailles.first)['nom']}';
        }
      }
    } catch (e) {
      _erreur = 'Impossible de contacter le serveur';
    }
    if (mounted) setState(() => _chargement = false);
  }

  double get _prix {
    final base = nombre(widget.pizza['prix']);
    final t = _tailles.where((t) => t['nom'] == _taille);
    final supplement = t.isEmpty ? 0.0 : nombre(t.first['supplement']);
    final prixG = _garnitures
        .where((g) => _choisies.contains(g['nom']))
        .fold(0.0, (s, g) => s + nombre(g['prix']));
    return calculPrix(
        base: base,
        supplementTaille: supplement,
        pate: _pate,
        prixGarnitures: prixG);
  }

  void _ajouter() {
    if (connexionRequise(context)) return;
    Cart.instance.add(CartItem(
      id: widget.pizza['id'] as int,
      nom: '${widget.pizza['nom']}',
      prixUnitaire: _prix,
      taille: _taille ?? 'Moyenne',
      pate: _pate,
      garnitures: _choisies.toList(),
      quantite: _quantite,
    ));
    toast(context, 'Ajoutée au panier');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.pizza['nom']}')),
      body: Etat(
        chargement: _chargement,
        erreur: _erreur,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.asset(
                  imagePizza(widget.pizza['nom']),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Center(
                      child: Text('🍕', style: TextStyle(fontSize: 64))),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('${widget.pizza['description'] ?? ''}',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            const Text('Taille',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              spacing: 8,
              children: [
                for (final t in _tailles)
                  ChoiceChip(
                    label: Text(
                        '${t['nom']} (${nombre(t['supplement']) >= 0 ? '+' : ''}${dt(nombre(t['supplement']))})'),
                    selected: _taille == t['nom'],
                    onSelected: (_) => setState(() => _taille = '${t['nom']}'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Pâte', style: TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              spacing: 8,
              children: [
                for (final p in pates)
                  ChoiceChip(
                    label: Text(p == 'Épaisse' ? 'Épaisse (+${dt(prixPateEpaisse)})' : p),
                    selected: _pate == p,
                    onSelected: (_) => setState(() => _pate = p),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Garnitures',
                style: TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              spacing: 8,
              children: [
                for (final g in _garnitures)
                  FilterChip(
                    label: Text('${g['nom']} (+${dt(nombre(g['prix']))})'),
                    selected: _choisies.contains(g['nom']),
                    onSelected: (v) => setState(() => v
                        ? _choisies.add('${g['nom']}')
                        : _choisies.remove('${g['nom']}')),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                    onPressed: _quantite > 1
                        ? () => setState(() => _quantite--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline)),
                Text('$_quantite', style: const TextStyle(fontSize: 20)),
                IconButton(
                    onPressed: () => setState(() => _quantite++),
                    icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _taille == null ? null : _ajouter,
              child: Text('Ajouter au panier - ${dt(_prix * _quantite)}'),
            ),
          ],
        ),
      ),
    );
  }
}
