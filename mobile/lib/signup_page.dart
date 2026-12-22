
import 'package:flutter/material.dart';
import 'api_client.dart';
import 'common.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _username = TextEditingController();
  final _telephone = TextEditingController();
  final _password = TextEditingController();

  String? _erreur;
  bool _chargement = false;
  bool _masquerPassword = true;

  static const Color _dor = Color(0xFFF8D28A);
  static const Color _bordeaux = Color(0xFF2D080A);
  static const Color _rougeBouton = Color(0xFFBD202E);

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _username.dispose();
    _telephone.dispose();
    _password.dispose();
    super.dispose();
  }

  // ================= INSCRIPTION =================

  Future<void> _inscription() async {
    setState(() {
      _erreur = null;
      _chargement = true;
    });

    try {
      final r = await ApiClient.post('/signup', {
        'nom': _nom.text,
        'prenom': _prenom.text,
        'username': _username.text,
        'telephone': _telephone.text,
        'password': _password.text,
      });

      if (!mounted) return;

      if (ApiClient.ok(r)) {
        toast(context, 'Inscription réussie, connectez-vous');
        Navigator.of(context).pop();
      } else {
        setState(() {
          _erreur = ApiClient.erreur(r);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _erreur = 'Impossible de contacter le serveur';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _chargement = false;
        });
      }
    }
  }

  // ================= CHAMP DE SAISIE =================

  Widget _champ({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    bool password = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              color: _dor,
              size: 19,
            ),
            const SizedBox(width: 9),
            Text(
              label,
              style: const TextStyle(
                color: _dor,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),

        const SizedBox(height: 8),

        TextField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: password && _masquerPassword,

          style: const TextStyle(
            color: Color(0xFF2B1111),
            fontSize: 14,
          ),

          decoration: InputDecoration(
            hintText: hint,

            hintStyle: const TextStyle(
              color: Colors.black45,
              fontSize: 13,
            ),

            prefixIcon: Icon(
              icon,
              color: const Color(0xFF8B5550),
              size: 21,
            ),

            suffixIcon: password
                ? IconButton(
                    onPressed: () {
                      setState(() {
                        _masquerPassword = !_masquerPassword;
                      });
                    },
                    icon: Icon(
                      _masquerPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: const Color(0xFF8B5550),
                      size: 21,
                    ),
                  )
                : null,

            filled: true,
            fillColor: const Color(0xFFFFFAF5),

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: Color(0xFFA77B64),
                width: 1.2,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: Color(0xFFE8B95F),
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ================= MESSAGE ERREUR =================

  Widget _messageErreur() {
    if (_erreur == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: const Color(0xFF9B1520).withOpacity(0.35),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: const Color(0xFFE85B5B).withOpacity(0.5),
        ),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: Color(0xFFFFB5A8),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              _erreur!,
              style: const TextStyle(
                color: Color(0xFFFFD6CC),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= INTERFACE =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,

      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/wallpaper_login.png'),
            fit: BoxFit.cover,
          ),
        ),

        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.25),
                const Color(0xFF2D0005).withOpacity(0.55),
              ],
            ),
          ),

          child: SafeArea(
            child: Column(
              children: [

                // BARRE DE RETOUR

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),

                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new,
                          color: _dor,
                          size: 22,
                        ),
                      ),

                      const SizedBox(width: 8),

                      const Text(
                        'Créer un compte',
                        style: TextStyle(
                          color: _dor,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // FORMULAIRE

                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 15,
                      ),

                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 430,
                        ),

                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 25,
                          ),

                          decoration: BoxDecoration(
                            color: _bordeaux.withOpacity(0.93),

                            border: Border.all(
                              color: const Color(0xFFE8B95F),
                              width: 1.5,
                            ),

                            borderRadius: BorderRadius.circular(24),

                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.45),
                                blurRadius: 30,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [

                              // LOGO

                              const Text(
                                '🍕',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 48,
                                ),
                              ),

                              const SizedBox(height: 8),

                              // TITRE

                              const Text(
                                'Créer un compte',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _dor,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Georgia',
                                ),
                              ),

                              const SizedBox(height: 8),

                              const Text(
                                "Rejoignez l'univers Pizza Pete's !",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),

                              const SizedBox(height: 25),

                              // NOM

                              _champ(
                                label: 'Nom',
                                hint: 'Votre nom',
                                controller: _nom,
                                icon: Icons.person_outline,
                              ),

                              const SizedBox(height: 16),

                              // PRENOM

                              _champ(
                                label: 'Prénom',
                                hint: 'Votre prénom',
                                controller: _prenom,
                                icon: Icons.person,
                              ),

                              const SizedBox(height: 16),

                              // USERNAME

                              _champ(
                                label: "Nom d'utilisateur",
                                hint: 'Votre nom d’utilisateur',
                                controller: _username,
                                icon: Icons.account_circle_outlined,
                              ),

                              const SizedBox(height: 16),

                              // TELEPHONE

                              _champ(
                                label: 'Téléphone',
                                hint: 'Votre numéro de téléphone',
                                controller: _telephone,
                                icon: Icons.phone,
                                keyboard: TextInputType.phone,
                              ),

                              const SizedBox(height: 16),

                              // MOT DE PASSE

                              _champ(
                                label: 'Mot de passe',
                                hint: 'Choisissez un mot de passe',
                                controller: _password,
                                icon: Icons.lock_outline,
                                password: true,
                              ),

                              const SizedBox(height: 18),

                              // ERREUR

                              _messageErreur(),

                              const SizedBox(height: 15),

                              // BOUTON INSCRIPTION

                              SizedBox(
                                height: 52,

                                child: ElevatedButton(
                                  onPressed: _chargement
                                      ? null
                                      : _inscription,

                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _rougeBouton,
                                    foregroundColor: Colors.white,
                                    elevation: 5,

                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),

                                  child: _chargement
                                      ? const SizedBox(
                                          width: 23,
                                          height: 23,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Text(
                                          "S'inscrire",
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),

                              const SizedBox(height: 12),

                              // RETOUR CONNEXION

                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                },

                                child: const Text(
                                  'Déjà un compte ? Se connecter',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _dor,
                                    fontSize: 13,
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
