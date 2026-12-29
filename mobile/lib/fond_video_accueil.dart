// Fichier : fond_video_accueil.dart
// Fond de la page d'accueil : la vidéo de l'équipe (faite avec Gemini) en plein écran, en boucle et sans son.
// Tant que la vidéo n'est pas prête (ou si elle ne peut pas être lue), la photo de pizza s'affiche.
// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Lecteur vidéo (paquet video_player)
import 'package:video_player/video_player.dart';

// Fond vidéo (avec état : le lecteur)
class FondVideoAccueil extends StatefulWidget {
  // Constructeur constant
  const FondVideoAccueil({super.key});

  // Crée l'état du widget
  @override
  State<FondVideoAccueil> createState() => _FondVideoAccueilState();
}

// État du fond vidéo
class _FondVideoAccueilState extends State<FondVideoAccueil> {
  // Lecteur de la vidéo rangée dans assets/videos
  final VideoPlayerController _lecteur =
      VideoPlayerController.asset('assets/videos/pizza-accueil.mp4');
  // Vrai quand la vidéo est prête à être lue
  bool _prete = false;

  // Au démarrage : prépare et lance la vidéo
  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  // Prépare la vidéo : sans son, en boucle, puis lecture
  Future<void> _demarrer() async {
    // try : si la vidéo ne peut pas être lue, on garde la photo
    try {
      // Charge la vidéo
      await _lecteur.initialize();
      // Sans son (obligatoire pour la lecture automatique dans un navigateur)
      await _lecteur.setVolume(0);
      // Recommence à la fin
      await _lecteur.setLooping(true);
      // Lance la lecture
      await _lecteur.play();
      // Affiche la vidéo
      if (mounted) setState(() => _prete = true);
    } catch (_) {
      // Erreur : la photo de secours reste affichée
    }
  }

  // Quand on quitte la page : libère le lecteur
  @override
  void dispose() {
    _lecteur.dispose();
    super.dispose();
  }

  // Décrit l'affichage
  @override
  Widget build(BuildContext context) {
    // Calques superposés
    return Stack(
      // Chaque calque remplit tout le bandeau
      fit: StackFit.expand,
      children: [
        // Photo de secours, sous la vidéo
        Image.asset('assets/images/wallpaper.jpg', fit: BoxFit.cover),
        // La vidéo, qui apparaît en fondu quand elle est prête
        AnimatedOpacity(
          opacity: _prete ? 1 : 0,
          duration: const Duration(milliseconds: 800),
          child: _prete
              // FittedBox + cover : la vidéo remplit tout sans être déformée
              ? FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: _lecteur.value.size.width,
                    height: _lecteur.value.size.height,
                    child: VideoPlayer(_lecteur),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        // Voile sombre (plus foncé en bas) pour bien lire le texte
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x99240308), Color(0xCC240308), Color(0xEE1A0204)],
            ),
          ),
        ),
      ],
    );
  }
}
