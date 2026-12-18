import 'package:flutter/foundation.dart';

const prixPateEpaisse = 1.5;
const pates = ['Fine', 'Épaisse'];

double calculPrix({
  required double base,
  required double supplementTaille,
  required String pate,
  required double prixGarnitures,
}) {
  return base +
      supplementTaille +
      (pate == 'Épaisse' ? prixPateEpaisse : 0) +
      prixGarnitures;
}

class CartItem {
  final int id;
  final String nom;
  final double prixUnitaire;
  final String taille;
  final String pate;
  final List<String> garnitures;
  int quantite;

  CartItem({
    required this.id,
    required this.nom,
    required this.prixUnitaire,
    required this.taille,
    required this.pate,
    required this.garnitures,
    this.quantite = 1,
  });

  bool memeQue(CartItem o) =>
      id == o.id &&
      taille == o.taille &&
      pate == o.pate &&
      garnitures.join(',') == o.garnitures.join(',');

  Map<String, dynamic> toJson() => {
        'id': id,
        'quantite': quantite,
        'taille': taille,
        'pate': pate,
        'garnitures': garnitures,
      };
}

class Cart extends ChangeNotifier {
  static final Cart instance = Cart._();
  Cart._();

  final List<CartItem> items = [];

  void add(CartItem item) {
    final existants = items.where((e) => e.memeQue(item));
    if (existants.isNotEmpty) {
      existants.first.quantite += item.quantite;
    } else {
      items.add(item);
    }
    notifyListeners();
  }

  void changerQuantite(CartItem item, int delta) {
    item.quantite += delta;
    if (item.quantite <= 0) items.remove(item);
    notifyListeners();
  }

  void retirer(CartItem item) {
    items.remove(item);
    notifyListeners();
  }

  void vider() {
    items.clear();
    notifyListeners();
  }

  double get total =>
      items.fold(0.0, (somme, i) => somme + i.prixUnitaire * i.quantite);

  int get nombre => items.fold(0, (somme, i) => somme + i.quantite);
}
