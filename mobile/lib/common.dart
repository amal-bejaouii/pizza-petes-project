import 'package:flutter/material.dart';

const rouge = Color(0xFFA3232B);

String dt(num v) => '${v.toStringAsFixed(3)} DT';

double nombre(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

const statutLibelles = {
  'Confirmee': 'Confirmée',
  'En preparation': 'En préparation',
  'Prete': 'Prête',
  'En livraison': 'En livraison',
  'Livree': 'Livrée',
  'Recuperee': 'Récupérée',
};

String libStatut(String s) => statutLibelles[s] ?? s;

const etatsLivraison = {
  'EN_ROUTE': 'En route',
  'PROCHE': 'Proche',
  'ARRIVE': 'Arrivé',
  'RETARD': 'En retard',
  'CLIENT_INJOIGNABLE': 'Client injoignable',
};

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

// Date "2026-12-18T11:29:16.000+00:00" -> "18/12/2026 11:29"
String dateCourte(dynamic v) {
  if (v == null) return '';
  final d = DateTime.tryParse('$v')?.toLocal();
  if (d == null) return '$v';
  String deux(int n) => n.toString().padLeft(2, '0');
  return '${deux(d.day)}/${deux(d.month)}/${d.year} ${deux(d.hour)}:${deux(d.minute)}';
}

class Session {
  static Map<String, dynamic>? user;
  static String role = 'CLIENT';
}

// Ecran de chargement / erreur / contenu
class Etat extends StatelessWidget {
  final bool chargement;
  final String? erreur;
  final Widget child;
  final VoidCallback? recharger;

  const Etat({
    super.key,
    required this.chargement,
    required this.erreur,
    required this.child,
    this.recharger,
  });

  @override
  Widget build(BuildContext context) {
    if (chargement) return const Center(child: CircularProgressIndicator());
    if (erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(erreur!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              if (recharger != null)
                OutlinedButton(
                    onPressed: recharger, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
    }
    return child;
  }
}
