// Fichier : signup_page.dart
// Page d'inscription mobile d'un nouveau client (US04).

// Widgets Material de Flutter
import 'package:flutter/material.dart';
// Appels à l'API Spring Boot
import 'api_client.dart';
// Outils communs (couleurs, Session, toast...)
import 'common.dart';

// Widget avec état (son affichage change)
class SignupPage extends StatefulWidget {
  // Constructeur constant
  const SignupPage({super.key});

  // Redéfinit une méthode de la classe parente
  @override
  // Crée l'objet d'état
  State<SignupPage> createState() => _SignupPageState();
}

// État de la page d'inscription
class _SignupPageState extends State<SignupPage> {
  // Contrôleur du champ nom
  final _nom = TextEditingController();
  // Contrôleur du champ prénom
  final _prenom = TextEditingController();
  // Contrôleur du champ username
  final _username = TextEditingController();
  // Contrôleur du champ téléphone
  final _telephone = TextEditingController();
  // Contrôleur du champ mot de passe
  final _password = TextEditingController();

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

  // Redéfinit une méthode de la classe parente
  @override
  // Appelée quand la page est détruite
  void dispose() {
    // Libère la mémoire du contrôleur
    _nom.dispose();
    // Libère la mémoire du contrôleur
    _prenom.dispose();
    // Libère la mémoire du contrôleur
    _username.dispose();
    // Libère la mémoire du contrôleur
    _telephone.dispose();
    // Libère la mémoire du contrôleur
    _password.dispose();
    // Appelle la version parente
    super.dispose();
  }

  // ================= INSCRIPTION =================

  // Envoie l'inscription au serveur
  // Fenêtre de bienvenue : affiche le code promo offert (GET /api/promo/bienvenue)
  Future<void> _bienvenue() async {
    Map<String, dynamic>? promo;
    try {
      final r = await ApiClient.get('/promo/bienvenue');
      if (ApiClient.ok(r)) {
        promo = Map<String, dynamic>.from(ApiClient.decode(r) as Map);
      }
    } catch (_) {
      // Serveur injoignable : pas de fenêtre
    }
    if (promo == null || !mounted) return;
    // Copie non nulle du code (utilisée dans la fenêtre)
    final p = promo;
    // Montant minimum du code (texte vide s'il n'y en a pas)
    final minimum = nombre(p['minimum']);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bienvenue chez Pizza Pete\'s ! 🍕'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Votre cadeau : -${p['pourcentage']} % sur votre première commande'
                '${minimum > 0 ? ' dès ${dt(minimum)}' : ''}.'),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: rouge, width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText('${p['code']}',
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2)),
            ),
            const SizedBox(height: 10),
            const Text('Saisissez ce code dans votre panier.',
                style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Super, merci !')),
        ],
      ),
    );
  }

  Future<void> _inscription() async {
    // Met à jour l'affichage :
    setState(() {
      // efface l'erreur
      _erreur = null;
      // affiche le chargement
      _chargement = true;
    });

    // try : gestion des erreurs
    try {
      // POST /api/signup avec :
      final r = await ApiClient.post('/signup', {
        // nom
        'nom': _nom.text,
        // prénom
        'prenom': _prenom.text,
        // username
        'username': _username.text,
        // téléphone
        'telephone': _telephone.text,
        // mot de passe (crypté par le serveur)
        'password': _password.text,
      });

      // Page fermée entre-temps : on arrête
      if (!mounted) return;

      // Inscription réussie...
      if (ApiClient.ok(r)) {
        // ... message de bienvenue avec le code promo offert...
        await _bienvenue();
        // La page a pu être fermée pendant la fenêtre
        if (!mounted) return;
        // ... message...
        toast(context, 'Inscription réussie, connectez-vous');
        // ... et retour à la page de connexion
        Navigator.of(context).pop();
      // Sinon...
      } else {
        // ... met à jour l'affichage :
        setState(() {
          // message d'erreur du serveur (400, 409...)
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

  // ================= CHAMP DE SAISIE =================

  // Fabrique un champ de saisie avec son titre
  Widget _champ({
    // titre
    required String label,
    // texte d'aide
    required String hint,
    // contrôleur
    required TextEditingController controller,
    // icône
    required IconData icon,
    // vrai pour un mot de passe
    bool password = false,
    // type de clavier
    TextInputType keyboard = TextInputType.text,
  }) {
    // Éléments en colonne
    return Column(
      // Alignement perpendiculaire des éléments
      crossAxisAlignment: CrossAxisAlignment.start,
      // Liste des éléments enfants
      children: [
        // Éléments en ligne
        Row(
          // Liste des éléments enfants
          children: [
            // Icône
            Icon(
              icon,
              // Couleur
              color: _dor,
              // Taille
              size: 19,
            ),
            // Espace horizontal
            const SizedBox(width: 9),
            // Texte affiché
            Text(
              label,
              // Style
              style: const TextStyle(
                // Couleur
                color: _dor,
                // Épaisseur du texte
                fontWeight: FontWeight.bold,
                // Taille du texte
                fontSize: 14,
              ),
            ),
          ],
        ),

        // Espace vertical
        const SizedBox(height: 8),

        // Champ de saisie
        TextField(
          // Contrôleur du champ
          controller: controller,
          // Type de clavier
          keyboardType: keyboard,
          // Texte masqué pour un mot de passe
          obscureText: password && _masquerPassword,

          // Style
          style: const TextStyle(
            // Couleur
            color: Color(0xFF2B1111),
            // Taille du texte
            fontSize: 14,
          ),

          // Apparence du champ
          decoration: InputDecoration(
            // Texte d'aide
            hintText: hint,

            // Style du texte d'aide
            hintStyle: const TextStyle(
              // Couleur
              color: Colors.black45,
              // Taille du texte
              fontSize: 13,
            ),

            // Icône
            prefixIcon: Icon(
              icon,
              // Couleur
              color: const Color(0xFF8B5550),
              // Taille
              size: 21,
            ),

            // Icône à droite, seulement pour un mot de passe
            suffixIcon: password
                // Bouton icône
                ? IconButton(
                    // au clic :
                    onPressed: () {
                      // Met à jour l'état et redessine la page
                      setState(() {
                        // inverse masqué / visible
                        _masquerPassword = !_masquerPassword;
                      });
                    },
                    // Icône
                    icon: Icon(
                      // œil barré si masqué...
                      _masquerPassword
                          // ... (masqué)...
                          ? Icons.visibility_off
                          // ... œil ouvert sinon
                          : Icons.visibility,
                      // Couleur
                      color: const Color(0xFF8B5550),
                      // Taille
                      size: 21,
                    ),
                  )
                // pas d'icône sinon
                : null,

            // Fond rempli
            filled: true,
            // Couleur du fond
            fillColor: const Color(0xFFFFFAF5),

            // Marge intérieure du champ
            contentPadding: const EdgeInsets.symmetric(
              // Marge horizontale
              horizontal: 14,
              // Marge verticale
              vertical: 15,
            ),

            // Bordure normale
            enabledBorder: OutlineInputBorder(
              // Coins arrondis
              borderRadius: BorderRadius.circular(11),
              // Trait de la bordure
              borderSide: const BorderSide(
                // Couleur
                color: Color(0xFFA77B64),
                // Largeur
                width: 1.2,
              ),
            ),

            // Bordure quand le champ est actif
            focusedBorder: OutlineInputBorder(
              // Coins arrondis
              borderRadius: BorderRadius.circular(11),
              // Trait de la bordure
              borderSide: const BorderSide(
                // Couleur
                color: Color(0xFFE8B95F),
                // Largeur
                width: 2,
              ),
            ),
          ),
        ),
      ],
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

    // Boîte
    return Container(
      // Largeur
      width: double.infinity,
      // Marge intérieure
      padding: const EdgeInsets.all(12),

      // Décoration
      decoration: BoxDecoration(
        // Fond rouge transparent
        color: const Color(0xFF9B1520).withOpacity(0.35),
        // Coins arrondis
        borderRadius: BorderRadius.circular(11),
        // Bordure
        border: Border.all(
          // Bordure rouge clair
          color: const Color(0xFFE85B5B).withOpacity(0.5),
        ),
      ),

      // Éléments en ligne
      child: Row(
        // Liste des éléments enfants
        children: [
          // Icône
          const Icon(
            Icons.error_outline,
            // Couleur
            color: Color(0xFFFFB5A8),
          ),

          // Espace horizontal
          const SizedBox(width: 10),

          // Prend la place restante
          Expanded(
            // Texte affiché
            child: Text(
              _erreur!,
              // Style
              style: const TextStyle(
                // Couleur
                color: Color(0xFFFFD6CC),
                // Taille du texte
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= INTERFACE =================

  // Redéfinit une méthode de la classe parente
  @override
  // Décrit l'affichage du widget
  Widget build(BuildContext context) {
    // Structure de la page
    return Scaffold(
      // Le contenu remonte quand le clavier s'ouvre
      resizeToAvoidBottomInset: true,

      // Contenu de la page
      body: Container(
        // Largeur
        width: double.infinity,
        // Hauteur
        height: double.infinity,

        // Décoration
        decoration: const BoxDecoration(
          // Image
          image: DecorationImage(
            // Image de fond
            image: AssetImage('assets/wallpaper_login.png'),
            // Ajustement de l'image
            fit: BoxFit.cover,
          ),
        ),

        // Boîte
        child: Container(
          // Décoration
          decoration: BoxDecoration(
            // Voile dégradé par-dessus l'image
            gradient: LinearGradient(
              // Début du dégradé
              begin: Alignment.topCenter,
              // Fin du dégradé
              end: Alignment.bottomCenter,
              // Couleurs du dégradé
              colors: [
                // Noir transparent
                Colors.black.withOpacity(0.25),
                // Bordeaux transparent
                const Color(0xFF2D0005).withOpacity(0.55),
              ],
            ),
          ),

          // Évite les bords de l'écran
          child: SafeArea(
            // Éléments en colonne
            child: Column(
              // Liste des éléments enfants
              children: [

                // BARRE DE RETOUR

                // Ajoute une marge autour
                Padding(
                  // Marge intérieure
                  padding: const EdgeInsets.symmetric(
                    // Marge horizontale
                    horizontal: 12,
                    // Marge verticale
                    vertical: 5,
                  ),

                  // Éléments en ligne
                  child: Row(
                    // Liste des éléments enfants
                    children: [
                      // Bouton icône
                      IconButton(
                        // Retour à la page précédente
                        onPressed: () => Navigator.of(context).pop(),
                        // Icône
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          // Couleur
                          color: _dor,
                          // Taille
                          size: 22,
                        ),
                      ),

                      // Espace horizontal
                      const SizedBox(width: 8),

                      // Texte affiché
                      const Text(
                        'Créer un compte',
                        // Style
                        style: TextStyle(
                          // Couleur
                          color: _dor,
                          // Taille du texte
                          fontSize: 19,
                          // Épaisseur du texte
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // FORMULAIRE

                // Prend la place restante
                Expanded(
                  // Centre le contenu
                  child: Center(
                    // Contenu défilant
                    child: SingleChildScrollView(
                      // Marge intérieure
                      padding: const EdgeInsets.symmetric(
                        // Marge horizontale
                        horizontal: 18,
                        // Marge verticale
                        vertical: 15,
                      ),

                      // Contenu
                      child: ConstrainedBox(
                        // Contraintes de taille
                        constraints: const BoxConstraints(
                          // Largeur maximale
                          maxWidth: 430,
                        ),

                        // Boîte
                        child: Container(
                          // Marge intérieure
                          padding: const EdgeInsets.symmetric(
                            // Marge horizontale
                            horizontal: 24,
                            // Marge verticale
                            vertical: 25,
                          ),

                          // Décoration
                          decoration: BoxDecoration(
                            // Fond bordeaux
                            color: _bordeaux.withOpacity(0.93),

                            // Bordure
                            border: Border.all(
                              // Couleur
                              color: const Color(0xFFE8B95F),
                              // Largeur
                              width: 1.5,
                            ),

                            // Coins arrondis
                            borderRadius: BorderRadius.circular(24),

                            // Ombres
                            boxShadow: [
                              // Une ombre
                              BoxShadow(
                                // Couleur
                                color: Colors.black.withOpacity(0.45),
                                // Flou de l'ombre
                                blurRadius: 30,
                                // Décalage de l'ombre
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),

                          // Éléments en colonne
                          child: Column(
                            // Alignement perpendiculaire des éléments
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            // Liste des éléments enfants
                            children: [

                              // LOGO

                              // Texte affiché
                              const Text(
                                '🍕',
                                // Alignement du texte
                                textAlign: TextAlign.center,
                                // Style
                                style: TextStyle(
                                  // Taille du texte
                                  fontSize: 48,
                                ),
                              ),

                              // Espace vertical
                              const SizedBox(height: 8),

                              // TITRE

                              // Texte affiché
                              const Text(
                                'Créer un compte',
                                // Alignement du texte
                                textAlign: TextAlign.center,
                                // Style
                                style: TextStyle(
                                  // Couleur
                                  color: _dor,
                                  // Taille du texte
                                  fontSize: 26,
                                  // Épaisseur du texte
                                  fontWeight: FontWeight.bold,
                                  // Police
                                  fontFamily: 'Georgia',
                                ),
                              ),

                              // Espace vertical
                              const SizedBox(height: 8),

                              // Texte affiché
                              const Text(
                                "Rejoignez l'univers Pizza Pete's !",
                                // Alignement du texte
                                textAlign: TextAlign.center,
                                // Style
                                style: TextStyle(
                                  // Couleur
                                  color: Colors.white,
                                  // Taille du texte
                                  fontSize: 13,
                                ),
                              ),

                              // Espace vertical
                              const SizedBox(height: 25),

                              // NOM

                              // Champ nom
                              _champ(
                                // Titre
                                label: 'Nom',
                                // Texte d'aide
                                hint: 'Votre nom',
                                // Contrôleur du champ
                                controller: _nom,
                                // Icône
                                icon: Icons.person_outline,
                              ),

                              // Espace vertical
                              const SizedBox(height: 16),

                              // PRENOM

                              // Champ prénom
                              _champ(
                                // Titre
                                label: 'Prénom',
                                // Texte d'aide
                                hint: 'Votre prénom',
                                // Contrôleur du champ
                                controller: _prenom,
                                // Icône
                                icon: Icons.person,
                              ),

                              // Espace vertical
                              const SizedBox(height: 16),

                              // USERNAME

                              // Champ username
                              _champ(
                                // Titre
                                label: "Nom d'utilisateur",
                                // Texte d'aide
                                hint: 'Votre nom d’utilisateur',
                                // Contrôleur du champ
                                controller: _username,
                                // Icône
                                icon: Icons.account_circle_outlined,
                              ),

                              // Espace vertical
                              const SizedBox(height: 16),

                              // TELEPHONE

                              // Champ téléphone
                              _champ(
                                // Titre
                                label: 'Téléphone',
                                // Texte d'aide
                                hint: 'Votre numéro de téléphone',
                                // Contrôleur du champ
                                controller: _telephone,
                                // Icône
                                icon: Icons.phone,
                                keyboard: TextInputType.phone,
                              ),

                              // Espace vertical
                              const SizedBox(height: 16),

                              // MOT DE PASSE

                              // Champ mot de passe
                              _champ(
                                // Titre
                                label: 'Mot de passe',
                                // Texte d'aide
                                hint: 'Choisissez un mot de passe',
                                // Contrôleur du champ
                                controller: _password,
                                // Icône
                                icon: Icons.lock_outline,
                                password: true,
                              ),

                              // Espace vertical
                              const SizedBox(height: 18),

                              // ERREUR

                              // Bloc d'erreur
                              _messageErreur(),

                              // Espace vertical
                              const SizedBox(height: 15),

                              // BOUTON INSCRIPTION

                              // Bouton d'inscription
                              SizedBox(
                                // Hauteur
                                height: 52,

                                // Bouton
                                child: ElevatedButton(
                                  // Action au clic :
                                  onPressed: _chargement
                                      // désactivé pendant l'envoi...
                                      ? null
                                      // ... sinon _inscription
                                      : _inscription,

                                  // Style
                                  style: ElevatedButton.styleFrom(
                                    // Couleur de fond
                                    backgroundColor: _rougeBouton,
                                    // Couleur du texte et des icônes
                                    foregroundColor: Colors.white,
                                    // Ombre (hauteur)
                                    elevation: 5,

                                    // Forme
                                    shape: RoundedRectangleBorder(
                                      // Coins arrondis
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),

                                  // Contenu : pendant l'envoi...
                                  child: _chargement
                                      // ... une petite roue...
                                      ? const SizedBox(
                                          // Largeur
                                          width: 23,
                                          // Hauteur
                                          height: 23,
                                          // Roue de chargement
                                          child: CircularProgressIndicator(
                                            // Couleur
                                            color: Colors.white,
                                            // Épaisseur du trait
                                            strokeWidth: 2,
                                          ),
                                        )
                                      // ... sinon le texte
                                      : const Text(
                                          "S'inscrire",
                                          // Style
                                          style: TextStyle(
                                            // Taille du texte
                                            fontSize: 17,
                                            // Épaisseur du texte
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),

                              // Espace vertical
                              const SizedBox(height: 12),

                              // RETOUR CONNEXION

                              // Lien de retour à la connexion
                              TextButton(
                                // Action au clic
                                onPressed: () {
                                  // Revient à la page précédente
                                  Navigator.of(context).pop();
                                },

                                // Texte affiché
                                child: const Text(
                                  'Déjà un compte ? Se connecter',
                                  // Alignement du texte
                                  textAlign: TextAlign.center,
                                  // Style
                                  style: TextStyle(
                                    // Couleur
                                    color: _dor,
                                    // Taille du texte
                                    fontSize: 13,
                                    // Épaisseur du texte
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
