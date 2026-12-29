// Fichier : cart.dart
// Panier de l'application mobile (gardé en mémoire) et calcul du prix d'une pizza.
// ChangeNotifier : prévient les pages quand le panier change
import 'package:flutter/foundation.dart';

// Supplément de la pâte épaisse : 1,5 DT
const prixPateEpaisse = 1.5;
// Pâtes possibles
const pates = ['Fine', 'Épaisse'];

// Calcule le prix d'une pizza personnalisée
double calculPrix({
  // prix de base
  required double base,
  // supplément de la taille
  required double supplementTaille,
  // pâte choisie
  required String pate,
  // total des garnitures
  required double prixGarnitures,
}) {
  // base...
  return base +
      // + taille...
      supplementTaille +
      // + 1,5 si pâte épaisse...
      (pate == 'Épaisse' ? prixPateEpaisse : 0) +
      // + garnitures
      prixGarnitures;
}

// Un article du panier
class CartItem {
  // Identifiant de la pizza
  final int id;
  // Nom
  final String nom;
  // Prix d'une unité
  final double prixUnitaire;
  // Taille
  final String taille;
  // Pâte
  final String pate;
  // Garnitures
  final List<String> garnitures;
  // Quantité (modifiable, donc pas final)
  int quantite;

  // Constructeur avec paramètres nommés
  CartItem({
    // identifiant obligatoire
    required this.id,
    // nom obligatoire
    required this.nom,
    // prix obligatoire
    required this.prixUnitaire,
    // taille obligatoire
    required this.taille,
    // pâte obligatoire
    required this.pate,
    // garnitures obligatoires
    required this.garnitures,
    // quantité 1 par défaut
    this.quantite = 1,
  });

  // Vrai si deux articles ont la même pizza et la même personnalisation :
  bool memeQue(CartItem o) =>
      // même pizza
      id == o.id &&
      // même taille
      taille == o.taille &&
      // même pâte
      pate == o.pate &&
      // mêmes garnitures
      garnitures.join(',') == o.garnitures.join(',');

  // Transforme l'article en JSON pour POST /api/commandes :
  Map<String, dynamic> toJson() => {
        // identifiant
        'id': id,
        // quantité
        'quantite': quantite,
        // taille
        'taille': taille,
        // pâte
        'pate': pate,
        // garnitures
        'garnitures': garnitures,
      };
}

// Le panier ; il prévient les pages à chaque changement
class Cart extends ChangeNotifier {
  // Un seul panier pour toute l'application (singleton)
  static final Cart instance = Cart._();
  // Constructeur privé
  Cart._();

  // Liste des articles
  final List<CartItem> items = [];

  // Ajoute un article
  void add(CartItem item) {
    // Cherche un article identique
    final existants = items.where((e) => e.memeQue(item));
    // S'il existe...
    if (existants.isNotEmpty) {
      // ... on augmente sa quantité
      existants.first.quantite += item.quantite;
    // Sinon...
    } else {
      // ... on ajoute l'article
      items.add(item);
    }
    // Prévient les pages (elles se redessinent)
    notifyListeners();
  }

  // Change une quantité (+1 ou -1)
  void changerQuantite(CartItem item, int delta) {
    // Applique le changement
    item.quantite += delta;
    // À 0, l'article est retiré
    if (item.quantite <= 0) items.remove(item);
    // Prévient les pages
    notifyListeners();
  }

  // Retire un article
  void retirer(CartItem item) {
    // Supprime de la liste
    items.remove(item);
    // Prévient les pages
    notifyListeners();
  }

  // Vide le panier
  void vider() {
    // Supprime tout
    items.clear();
    // Prévient les pages
    notifyListeners();
  }

  // Total du panier :
  double get total =>
      // somme de prix x quantité de chaque article
      items.fold(0.0, (somme, i) => somme + i.prixUnitaire * i.quantite);

  // Nombre total de pizzas
  int get nombre => items.fold(0, (somme, i) => somme + i.quantite);
}
