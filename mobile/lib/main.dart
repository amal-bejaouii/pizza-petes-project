// Fichier : main.dart
// Point d'entrée de l'application mobile Flutter.
// kIsWeb : vrai quand l'application tourne dans un navigateur
import 'package:flutter/foundation.dart' show kIsWeb;
// Widgets Material de Flutter (boutons, textes, couleurs...)
import 'package:flutter/material.dart';
// Page d'accueil de l'application
import 'accueil_page.dart';
import 'login_page.dart';
import 'signup_page.dart';

// Fonction lancée au démarrage
void main() {
  // Démarre l'application avec le widget MyApp
  runApp(const MyApp());
}

// Widget racine ; StatelessWidget = sans état qui change
class MyApp extends StatelessWidget {
  // Constructeur constant
  const MyApp({super.key});

  // On redéfinit la méthode build de la classe parente
  @override
  // build décrit l'interface à afficher
  Widget build(BuildContext context) {
    // MaterialApp : application avec le style Material
    return MaterialApp(
      // Titre de l'application
      title: "Pizza Pete's",
      // Thème :
      theme: ThemeData(
        // couleurs générées à partir du rouge de Pizza Pete's
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFA3232B)),
      ),
      // Fi Chrome, el app tji dima b taille iPhone 16
      // builder entoure toutes les pages :
      builder: (context, child) {
        // sur téléphone, on affiche la page telle quelle
        if (!kIsWeb) return child!;

        // Dans le navigateur : taille d'un iPhone 16 (393 x 852)
        const taille = Size(393, 852);
        // Fond gris autour du « téléphone »
        return ColoredBox(
          // Couleur gris foncé
          color: const Color(0xFF333333),
          // Centré dans la fenêtre
          child: Center(
            // Réduit si la fenêtre est trop petite
            child: FittedBox(
              // Réduction sans déformation
              fit: BoxFit.scaleDown,
              // Boîte de la taille du téléphone
              child: SizedBox.fromSize(
                // Taille fixe
                size: taille,
                // Fait croire aux pages que l'écran a cette taille
                child: MediaQuery(
                  // Copie des informations de l'écran avec la nouvelle taille
                  data: MediaQuery.of(context).copyWith(size: taille),
                  // Coupe ce qui dépasse
                  child: ClipRect(child: child!),
                ),
              ),
            ),
          ),
        );
      },
      // Première page affichée : l'accueil
      home: const AccueilPage(),
    );
  }
}
