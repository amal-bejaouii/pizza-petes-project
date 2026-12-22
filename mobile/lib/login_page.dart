
import 'package:flutter/material.dart';
import 'admin/admin_home.dart';
import 'api_client.dart';
import 'client/client_home.dart';
import 'common.dart';
import 'livreur/livreur_home.dart';
import 'signup_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _telephone = TextEditingController();
  final _password = TextEditingController();

  String _role = 'CLIENT';
  String? _erreur;
  bool _chargement = false;
  bool _masquerPassword = true;

  static const Color _dor = Color(0xFFF8D28A);
  static const Color _bordeaux = Color(0xFF2D080A);
  static const Color _rougeBouton = Color(0xFFBD202E);

  static const _chemins = {
    'CLIENT': '/login',
    'LIVREUR': '/login/livreur',
    'ADMIN': '/login/admin',
  };

  @override
  void dispose() {
    _telephone.dispose();
    _password.dispose();
    super.dispose();
  }

  // ================= CONNEXION =================

  Future<void> _connexion() async {
    setState(() {
      _erreur = null;
      _chargement = true;
    });

    try {
      final r = await ApiClient.post(_chemins[_role]!, {
        'telephone': _telephone.text,
        'password': _password.text,
      });

      if (!mounted) return;

      if (ApiClient.ok(r)) {
        Session.user = Map<String, dynamic>.from(ApiClient.decode(r));
        Session.role = _role;

        final Widget page = switch (_role) {
          'LIVREUR' => const LivreurHome(),
          'ADMIN' => const AdminHome(),
          _ => const ClientHome(),
        };

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => page),
        );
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

  // ================= CHAMPS DE SAISIE =================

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
              size: 21,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: _dor,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        TextField(
          controller: controller,
          obscureText: password && _masquerPassword,
          keyboardType: keyboard,
          onSubmitted: password ? (_) => _connexion() : null,
          style: const TextStyle(
            color: Color(0xFF2B1111),
            fontSize: 15,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: Colors.black45,
              fontSize: 14,
            ),

            prefixIcon: Icon(
              icon,
              color: const Color(0xFF8B5550),
            ),

            suffixIcon: password
                ? IconButton(
                    icon: Icon(
                      _masquerPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: const Color(0xFF8B5550),
                    ),
                    onPressed: () {
                      setState(() {
                        _masquerPassword = !_masquerPassword;
                      });
                    },
                  )
                : null,

            filled: true,
            fillColor: const Color(0xFFFFFAF5),

            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 17,
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFA77B64),
                width: 1.2,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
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

  // ================= CHOIX DU ROLE =================

  Widget _boutonRole(
    String valeur,
    String libelle,
    IconData icone,
  ) {
    final bool actif = _role == valeur;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _role = valeur;
            _erreur = null;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(
            vertical: 13,
            horizontal: 3,
          ),

          decoration: BoxDecoration(
            color: actif ? _dor : Colors.transparent,
            border: Border.all(
              color: _dor,
              width: 1.3,
            ),
            borderRadius: BorderRadius.circular(12),
          ),

          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icone,
                color: actif ? _bordeaux : _dor,
                size: 25,
              ),

              const SizedBox(height: 7),

              Text(
                libelle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: actif ? _bordeaux : _dor,
                  fontWeight: FontWeight.bold,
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

  Widget _messageErreur() {
    if (_erreur == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF9B1520).withOpacity(0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE85B5B).withOpacity(0.5),
        ),
      ),

      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: Color(0xFFFFB5A8),
            size: 22,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              _erreur!,
              style: const TextStyle(
                color: Color(0xFFFFD6CC),
                fontSize: 13,
                fontWeight: FontWeight.w500,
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
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 25,
                ),

                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 430,
                  ),

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 30,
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
                            fontSize: 55,
                          ),
                        ),

                        const SizedBox(height: 8),

                        // TITRE

                        const Text(
                          'Connexion',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _dor,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Georgia',
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          "Bienvenue chez Pizza Pete's",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // CHOIX DU ROLE

                        const Text(
                          'Je me connecte en tant que',
                          style: TextStyle(
                            color: _dor,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 14),

                        Row(
                          children: [
                            _boutonRole(
                              'CLIENT',
                              'Client',
                              Icons.person,
                            ),

                            _boutonRole(
                              'LIVREUR',
                              'Livreur',
                              Icons.delivery_dining,
                            ),

                            _boutonRole(
                              'ADMIN',
                              'Administrateur',
                              Icons.admin_panel_settings,
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        // TELEPHONE

                        _champ(
                          label: 'Numéro de téléphone',
                          hint: 'Votre numéro de téléphone',
                          controller: _telephone,
                          icon: Icons.phone,
                          keyboard: TextInputType.phone,
                        ),

                        const SizedBox(height: 22),

                        // MOT DE PASSE

                        _champ(
                          label: 'Mot de passe',
                          hint: 'Votre mot de passe',
                          controller: _password,
                          icon: Icons.lock,
                          password: true,
                        ),

                        const SizedBox(height: 18),

                        // ERREUR

                        _messageErreur(),

                        const SizedBox(height: 15),

                        // BOUTON CONNEXION

                        SizedBox(
                          height: 54,

                          child: ElevatedButton(
                            onPressed:
                                _chargement ? null : _connexion,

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
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Se connecter',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),

                        // CREER UN COMPTE

                        if (_role == 'CLIENT') ...[
                          const SizedBox(height: 20),

                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color: _dor.withOpacity(0.5),
                                ),
                              ),

                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const SignupPage(),
                                    ),
                                  );
                                },

                                child: const Text(
                                  'Créer un compte',
                                  style: TextStyle(
                                    color: _dor,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              Expanded(
                                child: Container(
                                  height: 1,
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
