import 'package:flutter/material.dart';
import 'client/menu_tab.dart';
import 'login_page.dart';
import 'signup_page.dart';

// US01 : page d'accueil (même contenu que la page d'accueil du site)
class AccueilPage extends StatelessWidget {
  const AccueilPage({super.key});

  void _ouvrir(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    const or = PizzaColors.or;

    Widget bouton(String texte, Color fond, Color texteCouleur,
        VoidCallback action, {bool contour = false}) {
      return SizedBox(
        width: double.infinity,
        child: contour
            ? OutlinedButton(
                onPressed: action,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(texte),
              )
            : FilledButton(
                onPressed: action,
                style: FilledButton.styleFrom(
                  backgroundColor: fond,
                  foregroundColor: texteCouleur,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(texte),
              ),
      );
    }

    return Scaffold(
      backgroundColor: PizzaColors.fondBas,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bandeau avec la photo de pizza, comme sur le site
            Container(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/wallpaper.jpg'),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                      Color(0xB3240308), BlendMode.darken),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset('assets/images/logo.png',
                        height: 90,
                        errorBuilder: (_, __, ___) => const Text('🍕',
                            style: TextStyle(fontSize: 64))),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "BIENVENUE CHEZ PIZZA PETE'S",
                    style: TextStyle(
                        color: or, letterSpacing: 2, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Trouver la meilleure',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'Pizza pour vous!',
                    style: TextStyle(
                        color: or, fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Ingrédients Frais, Goût Authentique.',
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Découvrez le délicieux goût de la pizza préparée '
                    'fraîchement, fabriquée avec des ingrédients de qualité '
                    'et une passion pour la cuisine italienne. Chaque tranche '
                    'vous offre une expérience unique!',
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  bouton("S'inscrire", PizzaColors.rouge, Colors.white,
                      () => _ouvrir(context, const SignupPage())),
                  const SizedBox(height: 10),
                  bouton('Se connecter', Colors.transparent, Colors.white,
                      () => _ouvrir(context, const LoginPage()),
                      contour: true),
                  const SizedBox(height: 10),
                  bouton('Découvrez notre menu', PizzaColors.orBouton,
                      PizzaColors.barre,
                      () => _ouvrir(context, const MenuVisiteurPage())),
                ],
              ),
            ),

            // Pied de page, comme sur le site
            Container(
              color: const Color(0xFFF5E6C8),
              padding: const EdgeInsets.all(24),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Bienvenue chez Pizza Pete's ! Nous vous proposons de "
                    'délicieuses pizzas préparées avec des ingrédients frais '
                    'et beaucoup de passion.',
                    style: TextStyle(color: Colors.black87),
                  ),
                  SizedBox(height: 16),
                  Text('Nos Localisations',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B1A1A))),
                  Text('📍 Bizerte Centre Ville 7000'),
                  SizedBox(height: 12),
                  Text('Contact Us',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B1A1A))),
                  Text('📞 +216 21 345 678'),
                  SizedBox(height: 16),
                  Center(
                    child: Text("© 2026 Pizza Pete's. All Rights Reserved.",
                        style: TextStyle(fontSize: 12, color: Colors.black54)),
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

// US02 : un visiteur peut consulter le menu sans compte
class MenuVisiteurPage extends StatelessWidget {
  const MenuVisiteurPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notre menu'),
        backgroundColor: PizzaColors.barre,
        foregroundColor: PizzaColors.or,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginPage())),
            child: const Text('Se connecter',
                style: TextStyle(color: PizzaColors.or)),
          ),
        ],
      ),
      body: const MenuTab(),
    );
  }
}
