
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'accueil_page.dart';
import 'login_page.dart';
import 'signup_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Pizza Pete's",

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFA3232B),
        ),
      ),

      // Routes de navigation
      routes: {
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignupPage(),
      },

      // Taille iPhone 16 sur Chrome
      builder: (context, child) {
        if (!kIsWeb) return child!;

        const taille = Size(393, 852);

        return ColoredBox(
          color: const Color(0xFF333333),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox.fromSize(
                size: taille,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(size: taille),
                  child: ClipRect(child: child!),
                ),
              ),
            ),
          ),
        );
      },

      home: const AccueilPage(),
    );
  }
}
