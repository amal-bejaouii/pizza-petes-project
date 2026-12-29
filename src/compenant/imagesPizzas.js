// Fichier : imagesPizzas.js
// Images, catégories et infos d'affichage des pizzas, partagées par le menu, le détail et les favoris.

// Photo de la pizza Neptune
import neptune from "../assets/images/thon.png";
// Photo de la Margherita
import margherita from "../assets/images/Margherita.png";
// Photo de la Pepperoni
import pepperoni from "../assets/images/pepperoni.png";
// Photo de la 4 Fromages
import fromages from "../assets/images/fromage.png";
// Photo de la Végétarienne (photo libre CC0, retouchée au style du menu)
import vegetarienne from "../assets/images/vegetarienne.jpg";
// Photo de la Poulet BBQ (photo libre CC0, retouchée au style du menu)
import pouletBbq from "../assets/images/poulet-bbq.jpg";
// Photo de la Tunisienne (photo libre CC0, retouchée au style du menu)
import tunisienne from "../assets/images/tunisienne.jpg";

// Met un texte en minuscules sans accents (pour comparer les noms)
export function normaliser(texte) {
  // "Végétarienne" devient "vegetarienne"
  return (texte || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
}

// Infos d'affichage de chaque pizza, rangées par nom normalisé
const INFOS = {
  // Pizza 1
  neptune: { image: neptune, categories: ["Classiques", "Mer"], badge: "Populaire" },
  // Pizza 2
  margherita: { image: margherita, categories: ["Classiques", "Végétariennes"], badge: null },
  // Pizza 3
  pepperoni: { image: pepperoni, categories: ["Classiques", "Épicées"], badge: "Best-seller" },
  // Pizza 4
  "4 fromages": { image: fromages, categories: ["Végétariennes"], badge: null },
  // Nouvelle pizza 5
  vegetarienne: { image: vegetarienne, categories: ["Nouveautés", "Végétariennes"], badge: "Nouveau" },
  // Nouvelle pizza 6
  "poulet bbq": { image: pouletBbq, categories: ["Nouveautés"], badge: "Nouveau" },
  // Nouvelle pizza 7
  tunisienne: { image: tunisienne, categories: ["Nouveautés", "Épicées"], badge: "Épicée" },
};

// Les 4 premières pizzas sont aussi reconnues par leur id (si l'admin les renomme)
const NOMS_PAR_ID = { 1: "neptune", 2: "margherita", 3: "pepperoni", 4: "4 fromages" };

// Renvoie les infos d'une pizza (image, catégories, badge) à partir de son id et de son nom
export function infosPizza(id, nom) {
  // Cherche d'abord par nom, puis par id ; objet vide pour une pizza ajoutée par l'admin
  return INFOS[normaliser(nom)] || INFOS[NOMS_PAR_ID[Number(id)]] || { image: null, categories: [], badge: null };
}

// Raccourci : seulement l'image (null si la pizza n'en a pas)
export function imagePizza(id, nom) {
  // Image trouvée ou null
  return infosPizza(id, nom).image;
}

// Liste des filtres affichés au-dessus du menu
export const CATEGORIES = ["Toutes", "Classiques", "Nouveautés", "Végétariennes", "Épicées", "Mer"];
