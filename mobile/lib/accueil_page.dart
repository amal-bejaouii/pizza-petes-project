// Fichier : accueil_page.dart
// US01 : page d'accueil du mobile ; US02 : menu accessible aux visiteurs sans compte.
// Widgets Material
import 'package:flutter/material.dart';
// Onglet du menu (réutilisé pour les visiteurs)
import 'client/menu_tab.dart';
// Page de connexion
import 'login_page.dart';
// Page d'inscription
import 'signup_page.dart';
// Fond vidéo de l'accueil
import 'fond_video_accueil.dart';

// US01 : page d'accueil (même contenu que la page d'accueil du site)
// Page d'accueil (sans état qui change)
class AccueilPage extends StatelessWidget {
  // Constructeur constant
  const AccueilPage({super.key});

  // Ouvre une autre page
  void _ouvrir(BuildContext context, Widget page) {
    // Ajoute la page sur la pile de navigation
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  // Redéfinit build
  @override
  // Décrit l'interface
  Widget build(BuildContext context) {
    // Couleur dorée du thème
    const or = PizzaColors.or;

    // Petite fonction qui fabrique un bouton :
    Widget bouton(String texte, Color fond, Color texteCouleur,
        // texte, couleurs, action, et contour facultatif
        VoidCallback action, {bool contour = false}) {
      // Bouton aussi large que l'écran
      return SizedBox(
        // Largeur maximale
        width: double.infinity,
        // Avec contour...
        child: contour
            // ... bouton à bordure blanche
            ? OutlinedButton(
                // action au clic
                onPressed: action,
                // style :
                style: OutlinedButton.styleFrom(
                  // texte blanc
                  foregroundColor: Colors.white,
                  // bordure blanche
                  side: const BorderSide(color: Colors.white),
                  // marge intérieure
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                // texte du bouton
                child: Text(texte),
              )
            // Sinon bouton plein
            : FilledButton(
                // action au clic
                onPressed: action,
                // style :
                style: FilledButton.styleFrom(
                  // couleur de fond
                  backgroundColor: fond,
                  // couleur du texte
                  foregroundColor: texteCouleur,
                  // marge intérieure
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                // texte du bouton
                child: Text(texte),
              ),
      );
    }

    // Structure de la page
    return Scaffold(
      // Couleur de fond
      backgroundColor: PizzaColors.fondBas,
      // Contenu défilant
      body: SingleChildScrollView(
        // Colonne principale
        child: Column(
          // Éléments étirés sur toute la largeur
          crossAxisAlignment: CrossAxisAlignment.stretch,
          // Éléments :
          children: [
            // Bandeau avec la photo de pizza, comme sur le site
            // Bandeau du haut
            // Calques : la vidéo en fond, le contenu par-dessus
            Stack(
              children: [
                // Fond : la vidéo de l'équipe en plein écran (boucle, sans son)
                const Positioned.fill(child: FondVideoAccueil()),
            Container(
              // Marges intérieures (plus de place en haut pour voir la vidéo)
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
              // Hauteur minimale : au moins tout l'écran du téléphone
              constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height * 0.85),
              // Contenu du bandeau
              child: Column(
                // aligné à gauche
                crossAxisAlignment: CrossAxisAlignment.start,
                // éléments :
                children: [
                  // logo centré
                  Center(
                    // image du logo
                    child: Image.asset('assets/images/logo.png',
                        // hauteur 90
                        height: 90,
                        // si l'image manque, un emoji pizza
                        errorBuilder: (_, __, ___) => const Text('🍕',
                            style: TextStyle(fontSize: 64))),
                  ),
                  // espace
                  const SizedBox(height: 20),
                  // petit titre
                  const Text(
                    "BIENVENUE CHEZ PIZZA PETE'S",
                    // style doré
                    style: TextStyle(
                        color: or, letterSpacing: 2, fontSize: 13),
                  ),
                  // espace
                  const SizedBox(height: 8),
                  // titre principal
                  const Text(
                    'Trouver la meilleure',
                    // style blanc, grand, gras
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold),
                  ),
                  // suite du titre
                  const Text(
                    'Pizza pour vous!',
                    // style doré
                    style: TextStyle(
                        color: or, fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  // espace
                  const SizedBox(height: 12),
                  // sous-titre
                  const Text(
                    'Ingrédients Frais, Goût Authentique.',
                    // style blanc
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  // espace
                  const SizedBox(height: 10),
                  // texte de présentation
                  const Text(
                    // (les morceaux de texte sont collés automatiquement)
                    'Découvrez le délicieux goût de la pizza préparée '
                    'fraîchement, fabriquée avec des ingrédients de qualité '
                    'et une passion pour la cuisine italienne. Chaque tranche '
                    'vous offre une expérience unique!',
                    // style gris clair
                    style: TextStyle(color: Colors.white70, height: 1.4),
                  ),
                  // espace
                  const SizedBox(height: 24),
                  // bouton S'inscrire...
                  bouton("S'inscrire", PizzaColors.rouge, Colors.white,
                      // ... qui ouvre l'inscription
                      () => _ouvrir(context, const SignupPage())),
                  // espace
                  const SizedBox(height: 10),
                  // bouton Se connecter...
                  bouton('Se connecter', Colors.transparent, Colors.white,
                      // ... qui ouvre la connexion...
                      () => _ouvrir(context, const LoginPage()),
                      // ... avec contour
                      contour: true),
                  // espace
                  const SizedBox(height: 10),
                  // bouton du menu...
                  bouton('Découvrez notre menu', PizzaColors.orBouton,
                      // ... couleur du texte...
                      PizzaColors.barre,
                      // ... qui ouvre le menu des visiteurs
                      () => _ouvrir(context, const MenuVisiteurPage())),
                ],
              ),
            ),
              ],
            ),

            // Pied de page, comme sur le site
            // Pied de page
            Container(
              // couleur beige
              color: const Color(0xFFF5E6C8),
              // marges
              padding: const EdgeInsets.all(24),
              // colonne
              child: const Column(
                // alignée à gauche
                crossAxisAlignment: CrossAxisAlignment.start,
                // éléments :
                children: [
                  // texte de présentation
                  Text(
                    "Bienvenue chez Pizza Pete's ! Nous vous proposons de "
                    'délicieuses pizzas préparées avec des ingrédients frais '
                    'et beaucoup de passion.',
                    // style
                    style: TextStyle(color: Colors.black87),
                  ),
                  // espace
                  SizedBox(height: 16),
                  // titre localisation
                  Text('Nos Localisations',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B1A1A))),
                  // adresse
                  Text('📍 Bizerte Centre Ville 7000'),
                  // espace
                  SizedBox(height: 12),
                  // titre contact
                  Text('Contact Us',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B1A1A))),
                  // téléphone
                  Text('📞 +216 21 345 678'),
                  // espace
                  SizedBox(height: 16),
                  // copyright centré
                  Center(
                    // texte
                    child: Text("© 2026 Pizza Pete's. All Rights Reserved.",
                        // style petit et gris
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
// Page du menu pour un visiteur
class MenuVisiteurPage extends StatelessWidget {
  // Constructeur constant
  const MenuVisiteurPage({super.key});

  // Redéfinit build
  @override
  // Décrit l'interface
  Widget build(BuildContext context) {
    // Structure de la page
    return Scaffold(
      // Barre du haut :
      appBar: AppBar(
        // titre
        title: const Text('Notre menu'),
        // couleur de fond
        backgroundColor: PizzaColors.barre,
        // couleur du texte
        foregroundColor: PizzaColors.or,
        // actions à droite :
        actions: [
          // bouton texte...
          TextButton(
            // ... qui ouvre la connexion...
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginPage())),
            // ... texte « Se connecter »
            child: const Text('Se connecter',
                style: TextStyle(color: PizzaColors.or)),
          ),
        ],
      ),
      // Contenu : l'onglet menu (l'ajout au panier demande un compte)
      body: const MenuTab(),
    );
  }
}
