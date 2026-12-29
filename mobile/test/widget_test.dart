// Fichier : test/widget_test.dart
// Test d'exemple créé automatiquement par Flutter (il vise l'application compteur du modèle de départ).
// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// Widgets Material
import 'package:flutter/material.dart';
// Outils de test de Flutter
import 'package:flutter_test/flutter_test.dart';

// Application à tester
import 'package:pizza_petes_mobile/main.dart';

// Point d'entrée des tests
void main() {
  // Déclare un test d'interface
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // Affiche l'application dans le test
    await tester.pumpWidget(const MyApp());

    // Verify that our counter starts at 0.
    // Vérifie qu'un texte « 0 » est affiché
    expect(find.text('0'), findsOneWidget);
    // Vérifie qu'aucun texte « 1 » n'est affiché
    expect(find.text('1'), findsNothing);

    // Tap the '+' icon and trigger a frame.
    // Appuie sur l'icône +
    await tester.tap(find.byIcon(Icons.add));
    // Redessine l'écran
    await tester.pump();

    // Verify that our counter has incremented.
    // Vérifie que « 0 » a disparu
    expect(find.text('0'), findsNothing);
    // Vérifie que « 1 » est affiché
    expect(find.text('1'), findsOneWidget);
  });
}
