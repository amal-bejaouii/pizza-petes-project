// Fichier : login_page.dart
// Page de connexion mobile avec choix du statut : Client, Livreur ou Administrateur.

// Widgets Material
import 'package:flutter/material.dart';
// Accueil de l'administrateur
import 'admin/admin_home.dart';
// Appels à l'API
import 'api_client.dart';
// Accueil du client
import 'client/client_home.dart';
// Outils communs (Session...)
import 'common.dart';
// Accueil du livreur
import 'livreur/livreur_home.dart';
// Page d'inscription
import 'signup_page.dart';

// Page avec état (les champs et le statut changent)
class LoginPage extends StatefulWidget {
  // Constructeur constant
  const LoginPage({super.key});

  // Redéfinit createState
  @override
  // Crée l'objet qui garde l'état de la page
  State<LoginPage> createState() => _LoginPageState();
}

// État de la page de connexion
class _LoginPageState extends State<LoginPage> {
  // Contrôleur du champ téléphone (lit le texte saisi)
  final _telephone = TextEditingController();
  // Contrôleur du champ mot de passe
  final _password = TextEditingController();

  // Statut choisi (Client par défaut)
  String _role = 'CLIENT';
  // Message d'erreur (null si aucun)
  String? _erreur;
  // Vrai pendant l'envoi
  bool _chargement = false;
  // Vrai tant que le mot de passe est masqué
  bool _masquerPassword = true;

  // Couleur dorée
  static const Color _dor = Color(0xFFF8D28A);
  // Couleur bordeaux
  static const Color _bordeaux = Color(0xFF2D080A);
  // Rouge du bouton
  static const Color _rougeBouton = Color(0xFFBD202E);

  // Route de connexion pour chaque statut :
  static const _chemins = {
    // client
    'CLIENT': '/login',
    // livreur
    'LIVREUR': '/login/livreur',
    // administrateur
    'ADMIN': '/login/admin',
  };

  // Redéfinit dispose
  @override
  // Appelée quand la page est détruite
  void dispose() {
    // Libère le contrôleur du téléphone
    _telephone.dispose();
    // Libère le contrôleur du mot de passe
    _password.dispose();
    // Appelle la version parente
    super.dispose();
  }

  // ================= CONNEXION =================

  // Envoie la connexion au serveur
  Future<void> _connexion() async {
    // Met à jour l'affichage :
    setState(() {
      // efface l'erreur
      _erreur = null;
      // affiche le chargement
      _chargement = true;
    });

    // try : gestion des erreurs
    try {
      // POST vers la route du statut choisi avec :
      final r = await ApiClient.post(_chemins[_role]!, {
        // le téléphone saisi
        'telephone': _telephone.text,
        // le mot de passe saisi
        'password': _password.text,
      });

      // Page fermée entre-temps : on arrête
      if (!mounted) return;

      // Connexion réussie...
      if (ApiClient.ok(r)) {
        // ... on garde l'utilisateur dans Session
        Session.user = Map<String, dynamic>.from(ApiClient.decode(r));
        // ... et son rôle
        Session.role = _role;

        // Choisit la page d'accueil selon le statut :
        final Widget page = switch (_role) {
          // livreur
          'LIVREUR' => const LivreurHome(),
          // administrateur
          'ADMIN' => const AdminHome(),
          // client (cas par défaut)
          _ => const ClientHome(),
        };

        // Remplace la page de connexion par cette page...
        Navigator.of(context).pushReplacement(
          // ... (on ne peut pas revenir en arrière)
          MaterialPageRoute(builder: (_) => page),
        );
      // Sinon...
      } else {
        // ... met à jour l'affichage :
        setState(() {
          // message d'erreur du serveur
          _erreur = ApiClient.erreur(r);
        });
      }
    // Serveur injoignable...
    } catch (e) {
      // ... si la page est encore ouverte...
      if (mounted) {
        // ... met à jour l'affichage :
        setState(() {
          // message
          _erreur = 'Impossible de contacter le serveur';
        });
      }
    // Dans tous les cas...
    } finally {
      // ... si la page est encore ouverte...
      if (mounted) {
        // ... met à jour l'affichage :
        setState(() {
          // fin du chargement
          _chargement = false;
        });
      }
    }
  }

  // ================= CHAMPS DE SAISIE =================

  // Fabrique un champ de saisie avec son titre
  Widget _champ({
    // titre affiché
    required String label,
    // texte d'aide dans le champ
    required String hint,
    // contrôleur du champ
    required TextEditingController controller,
    // icône
    required IconData icon,
    // vrai pour un mot de passe
    bool password = false,
    // type de clavier
    TextInputType keyboard = TextInputType.text,
  }) {
    // Colonne :
    return Column(
      // alignée à gauche
      crossAxisAlignment: CrossAxisAlignment.start,
      // éléments :
      children: [
        // ligne du titre
        Row(
          // éléments :
          children: [
            // icône...
            Icon(
              icon,
              // ... dorée...
              color: _dor,
              // ... taille 21
              size: 21,
            ),
            // espace
            const SizedBox(width: 10),
            // titre...
            Text(
              label,
              // ... style :
              style: const TextStyle(
                // doré
                color: _dor,
                // taille
                fontSize: 15,
                // gras
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        // espace
        const SizedBox(height: 10),

        // Champ de saisie
        TextField(
          // contrôleur
          controller: controller,
          // texte masqué pour un mot de passe
          obscureText: password && _masquerPassword,
          // type de clavier
          keyboardType: keyboard,
          // Entrée dans le mot de passe = connexion
          onSubmitted: password ? (_) => _connexion() : null,
          // style du texte saisi :
          style: const TextStyle(
            // couleur
            color: Color(0xFF2B1111),
            // taille
            fontSize: 15,
          ),
          // apparence du champ :
          decoration: InputDecoration(
            // texte d'aide
            hintText: hint,
            // style du texte d'aide :
            hintStyle: const TextStyle(
              // gris
              color: Colors.black45,
              // taille
              fontSize: 14,
            ),

            // icône à gauche
            prefixIcon: Icon(
              // icône
              icon,
              // couleur
              color: const Color(0xFF8B5550),
            ),

            // icône à droite, seulement pour un mot de passe :
            suffixIcon: password
                // bouton...
                ? IconButton(
                    // ... icône...
                    icon: Icon(
                      // ... œil barré si masqué...
                      _masquerPassword
                          // ... (masqué)...
                          ? Icons.visibility_off
                          // ... œil ouvert sinon
                          : Icons.visibility,
                      // couleur
                      color: const Color(0xFF8B5550),
                    ),
                    // au clic :
                    onPressed: () {
                      // met à jour l'affichage :
                      setState(() {
                        // inverse masqué / visible
                        _masquerPassword = !_masquerPassword;
                      });
                    },
                  )
                // pas d'icône sinon
                : null,

            // fond rempli
            filled: true,
            // couleur du fond
            fillColor: const Color(0xFFFFFAF5),

            // marges intérieures :
            contentPadding: const EdgeInsets.symmetric(
              // horizontale
              horizontal: 15,
              // verticale
              vertical: 17,
            ),

            // bordure normale :
            enabledBorder: OutlineInputBorder(
              // coins arrondis
              borderRadius: BorderRadius.circular(12),
              // trait :
              borderSide: const BorderSide(
                // couleur
                color: Color(0xFFA77B64),
                // épaisseur
                width: 1.2,
              ),
            ),

            // bordure quand le champ est actif :
            focusedBorder: OutlineInputBorder(
              // coins arrondis
              borderRadius: BorderRadius.circular(12),
              // trait :
              borderSide: const BorderSide(
                // couleur dorée
                color: Color(0xFFE8B95F),
                // épaisseur 2
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ================= CHOIX DU ROLE =================

  // Fabrique un bouton de statut
  Widget _boutonRole(
    // valeur (CLIENT, LIVREUR, ADMIN)
    String valeur,
    // texte affiché
    String libelle,
    // icône
    IconData icone,
  ) {
    // Vrai si ce statut est choisi
    final bool actif = _role == valeur;

    // Prend une part égale de la largeur
    return Expanded(
      // Détecte le clic
      child: GestureDetector(
        // au clic :
        onTap: () {
          // met à jour l'affichage :
          setState(() {
            // nouveau statut
            _role = valeur;
            // efface l'erreur
            _erreur = null;
          });
        },
        // Boîte animée (changement de couleur en douceur)
        child: AnimatedContainer(
          // durée de l'animation
          duration: const Duration(milliseconds: 250),
          // marge extérieure
          margin: const EdgeInsets.symmetric(horizontal: 4),
          // marge intérieure :
          padding: const EdgeInsets.symmetric(
            // verticale
            vertical: 13,
            // horizontale
            horizontal: 3,
          ),

          // décoration :
          decoration: BoxDecoration(
            // fond doré si choisi, transparent sinon
            color: actif ? _dor : Colors.transparent,
            // bordure :
            border: Border.all(
              // dorée
              color: _dor,
              // épaisseur
              width: 1.3,
            ),
            // coins arrondis
            borderRadius: BorderRadius.circular(12),
          ),

          // contenu en colonne :
          child: Column(
            // centré
            mainAxisAlignment: MainAxisAlignment.center,
            // éléments :
            children: [
              // icône...
              Icon(
                icone,
                // ... couleur selon l'état...
                color: actif ? _bordeaux : _dor,
                // ... taille
                size: 25,
              ),

              // espace
              const SizedBox(height: 7),

              // texte...
              Text(
                // ... du statut...
                libelle,
                // ... centré...
                textAlign: TextAlign.center,
                // ... style :
                style: TextStyle(
                  // couleur selon l'état
                  color: actif ? _bordeaux : _dor,
                  // gras
                  fontWeight: FontWeight.bold,
                  // taille
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= MESSAGE ERREUR =================

  // Fabrique le bloc du message d'erreur
  Widget _messageErreur() {
    // Pas d'erreur...
    if (_erreur == null) {
      // ... rien à afficher
      return const SizedBox.shrink();
    }

    // Boîte rouge :
    return Container(
      // toute la largeur
      width: double.infinity,
      // marge intérieure
      padding: const EdgeInsets.all(12),
      // décoration :
      decoration: BoxDecoration(
        // fond rouge transparent
        color: const Color(0xFF9B1520).withOpacity(0.35),
        // coins arrondis
        borderRadius: BorderRadius.circular(12),
        // bordure :
        border: Border.all(
          // rouge clair
          color: const Color(0xFFE85B5B).withOpacity(0.5),
        ),
      ),

      // contenu en ligne :
      child: Row(
        // éléments :
        children: [
          // icône d'erreur...
          const Icon(
            Icons.error_outline,
            // ... couleur...
            color: Color(0xFFFFB5A8),
            // ... taille
            size: 22,
          ),

          // espace
          const SizedBox(width: 10),

          // texte qui prend la place restante :
          Expanded(
            // texte...
            child: Text(
              // ... du message...
              _erreur!,
              // ... style :
              style: const TextStyle(
                // couleur
                color: Color(0xFFFFD6CC),
                // taille
                fontSize: 13,
                // épaisseur
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= INTERFACE =================

  // Redéfinit build
  @override
  // Décrit la page
  Widget build(BuildContext context) {
    // Structure de la page
    return Scaffold(
      // Le contenu remonte quand le clavier s'ouvre
      resizeToAvoidBottomInset: true,

      // Corps : boîte plein écran
      body: Container(
        // largeur maximale
        width: double.infinity,
        // hauteur maximale
        height: double.infinity,

        // décoration :
        decoration: const BoxDecoration(
          // image de fond :
          image: DecorationImage(
            // fichier de l'image
            image: AssetImage('assets/wallpaper_login.png'),
            // qui couvre tout l'écran
            fit: BoxFit.cover,
          ),
        ),

        // Voile dégradé par-dessus l'image
        child: Container(
          // décoration :
          decoration: BoxDecoration(
            // dégradé :
            gradient: LinearGradient(
              // du haut...
              begin: Alignment.topCenter,
              // ... vers le bas
              end: Alignment.bottomCenter,
              // couleurs :
              colors: [
                // noir transparent
                Colors.black.withOpacity(0.25),
                // bordeaux transparent
                const Color(0xFF2D0005).withOpacity(0.55),
              ],
            ),
          ),

          // Évite les bords de l'écran (encoche...)
          child: SafeArea(
            // Centré
            child: Center(
              // Défilement si l'écran est petit
              child: SingleChildScrollView(
                // marges :
                padding: const EdgeInsets.symmetric(
                  // horizontale
                  horizontal: 18,
                  // verticale
                  vertical: 25,
                ),

                // Largeur limitée :
                child: ConstrainedBox(
                  // contraintes :
                  constraints: const BoxConstraints(
                    // 430 pixels maximum
                    maxWidth: 430,
                  ),

                  // Carte du formulaire :
                  child: Container(
                    // marges intérieures :
                    padding: const EdgeInsets.symmetric(
                      // horizontale
                      horizontal: 24,
                      // verticale
                      vertical: 30,
                    ),

                    // décoration :
                    decoration: BoxDecoration(
                      // fond bordeaux
                      color: _bordeaux.withOpacity(0.93),

                      // bordure :
                      border: Border.all(
                        // dorée
                        color: const Color(0xFFE8B95F),
                        // épaisseur
                        width: 1.5,
                      ),

                      // coins arrondis
                      borderRadius: BorderRadius.circular(24),

                      // ombre :
                      boxShadow: [
                        // une ombre :
                        BoxShadow(
                          // couleur
                          color: Colors.black.withOpacity(0.45),
                          // flou
                          blurRadius: 30,
                          // décalage vers le bas
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),

                    // Contenu en colonne :
                    child: Column(
                      // éléments étirés
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      // éléments :
                      children: [

                        // LOGO

                        // emoji pizza...
                        const Text(
                          '🍕',
                          // ... centré...
                          textAlign: TextAlign.center,
                          // ... style :
                          style: TextStyle(
                            // grand
                            fontSize: 55,
                          ),
                        ),

                        // espace
                        const SizedBox(height: 8),

                        // TITRE

                        // titre...
                        const Text(
                          'Connexion',
                          // ... centré...
                          textAlign: TextAlign.center,
                          // ... style :
                          style: TextStyle(
                            // doré
                            color: _dor,
                            // taille
                            fontSize: 30,
                            // gras
                            fontWeight: FontWeight.bold,
                            // police
                            fontFamily: 'Georgia',
                          ),
                        ),

                        // espace
                        const SizedBox(height: 10),

                        // sous-titre...
                        const Text(
                          "Bienvenue chez Pizza Pete's",
                          // ... centré...
                          textAlign: TextAlign.center,
                          // ... style :
                          style: TextStyle(
                            // blanc
                            color: Colors.white,
                            // taille
                            fontSize: 15,
                          ),
                        ),

                        // espace
                        const SizedBox(height: 32),

                        // CHOIX DU ROLE

                        // texte au-dessus des statuts...
                        const Text(
                          'Je me connecte en tant que',
                          // ... style :
                          style: TextStyle(
                            // doré
                            color: _dor,
                            // taille
                            fontSize: 15,
                            // gras
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        // espace
                        const SizedBox(height: 14),

                        // ligne des trois boutons de statut :
                        Row(
                          // éléments :
                          children: [
                            // bouton Client
                            _boutonRole(
                              'CLIENT',
                              'Client',
                              Icons.person,
                            ),

                            // bouton Livreur
                            _boutonRole(
                              'LIVREUR',
                              'Livreur',
                              Icons.delivery_dining,
                            ),

                            // bouton Administrateur
                            _boutonRole(
                              'ADMIN',
                              'Administrateur',
                              Icons.admin_panel_settings,
                            ),
                          ],
                        ),

                        // espace
                        const SizedBox(height: 28),

                        // TELEPHONE

                        // champ du téléphone :
                        _champ(
                          // titre
                          label: 'Numéro de téléphone',
                          // aide
                          hint: 'Votre numéro de téléphone',
                          // contrôleur
                          controller: _telephone,
                          // icône
                          icon: Icons.phone,
                          // clavier téléphone
                          keyboard: TextInputType.phone,
                        ),

                        // espace
                        const SizedBox(height: 22),

                        // MOT DE PASSE

                        // champ du mot de passe :
                        _champ(
                          // titre
                          label: 'Mot de passe',
                          // aide
                          hint: 'Votre mot de passe',
                          // contrôleur
                          controller: _password,
                          // icône
                          icon: Icons.lock,
                          // champ masqué
                          password: true,
                        ),

                        // espace
                        const SizedBox(height: 18),

                        // ERREUR

                        // bloc d'erreur
                        _messageErreur(),

                        // espace
                        const SizedBox(height: 15),

                        // BOUTON CONNEXION

                        // bouton de connexion :
                        SizedBox(
                          // hauteur
                          height: 54,

                          // bouton...
                          child: ElevatedButton(
                            // ... action au clic :
                            onPressed:
                                // désactivé pendant l'envoi, sinon _connexion
                                _chargement ? null : _connexion,

                            // style :
                            style: ElevatedButton.styleFrom(
                              // rouge
                              backgroundColor: _rougeBouton,
                              // texte blanc
                              foregroundColor: Colors.white,
                              // ombre
                              elevation: 5,

                              // forme :
                              shape: RoundedRectangleBorder(
                                // coins arrondis
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),

                            // contenu : pendant l'envoi...
                            child: _chargement
                                // ... une petite roue...
                                ? const SizedBox(
                                    // largeur
                                    width: 24,
                                    // hauteur
                                    height: 24,
                                    // roue de chargement :
                                    child: CircularProgressIndicator(
                                      // blanche
                                      color: Colors.white,
                                      // fine
                                      strokeWidth: 2,
                                    ),
                                  )
                                // ... sinon le texte
                                : const Text(
                                    'Se connecter',
                                    // style :
                                    style: TextStyle(
                                      // taille
                                      fontSize: 18,
                                      // gras
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),

                        // CREER UN COMPTE

                        // Seulement pour le statut Client : lien d'inscription
                        if (_role == 'CLIENT') ...[
                          // espace
                          const SizedBox(height: 20),

                          // ligne :
                          Row(
                            // éléments :
                            children: [
                              // trait à gauche...
                              Expanded(
                                // ... boîte :
                                child: Container(
                                  // hauteur 1
                                  height: 1,
                                  // dorée
                                  color: _dor.withOpacity(0.5),
                                ),
                              ),

                              // bouton texte...
                              TextButton(
                                // ... au clic :
                                onPressed: () {
                                  // ouvre...
                                  Navigator.of(context).push(
                                    // ... la page...
                                    MaterialPageRoute(
                                      // ... d'inscription
                                      builder: (_) =>
                                          const SignupPage(),
                                    ),
                                  );
                                },

                                // texte...
                                child: const Text(
                                  'Créer un compte',
                                  // ... style :
                                  style: TextStyle(
                                    // doré
                                    color: _dor,
                                    // taille
                                    fontSize: 15,
                                    // gras
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              // trait à droite...
                              Expanded(
                                // ... boîte :
                                child: Container(
                                  // hauteur 1
                                  height: 1,
                                  // dorée
                                  color: _dor.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
