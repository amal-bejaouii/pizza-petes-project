import { useState } from "react";
import "./SurpriseMe.css";

// Mêmes choix et mêmes tarifs que la personnalisation (et le Backend)
const TAILLES = { Petite: -2, Moyenne: 0, Grande: 4 };
const PATES = { "Fine": 0, "Épaisse": 1.5 };
const GARNITURES = [
  "Champignons",
  "Olives",
  "Poivrons",
  "Oignons",
  "Mozzarella",
  "Jambon de dinde",
  "Poulet",
  "Thon"
];
const PRIX_GARNITURE = 1.5;

function auHasard(liste) {
  return liste[Math.floor(Math.random() * liste.length)];
}

// US18 (T26) : générer une pizza aléatoire
function genererPizza(pizzas) {
  const base = auHasard(pizzas);
  const taille = auHasard(Object.keys(TAILLES));
  const pate = auHasard(Object.keys(PATES));

  // Une ou deux garnitures différentes
  const restantes = [...GARNITURES];
  const garnitures = [];
  const nombre = 1 + Math.floor(Math.random() * 2);

  for (let i = 0; i < nombre; i++) {
    const index = Math.floor(Math.random() * restantes.length);
    garnitures.push(...restantes.splice(index, 1));
  }

  const prix =
    base.prix + TAILLES[taille] + PATES[pate] +
    garnitures.length * PRIX_GARNITURE;

  return {
    id: base.id,
    nom: base.nom,
    image: base.image,
    prix: Number(prix.toFixed(3)),
    taille,
    pate,
    garnitures
  };
}

function SurpriseMe({ pizzas }) {
  const [surprise, setSurprise] = useState(null);
  const [ajoutee, setAjoutee] = useState(false);

  function surprendre() {
    setSurprise(genererPizza(pizzas));
    setAjoutee(false);
  }

  // US18 (T27) : ajouter la pizza surprise au panier
  function ajouterAuPanier() {
    let panier = [];

    try {
      panier = JSON.parse(localStorage.getItem("panier") || "[]");
      if (!Array.isArray(panier)) panier = [];
    } catch {
      panier = [];
    }

    const article = { ...surprise, quantite: 1 };
    delete article.image;

    panier.push({ ...article, cartId: `${surprise.id}-${Date.now()}` });
    localStorage.setItem("panier", JSON.stringify(panier));
    setAjoutee(true);
  }

  return (
    <section className="surprise">

      {/* US18 (T25) : bouton Surprise Me */}
      <button type="button" className="surprise-btn" onClick={surprendre}>
        🎲 Surprise Me
      </button>

      {/* US18 (T27) : afficher le résultat */}
      {surprise && (
        <div className="surprise-carte" aria-live="polite">
          {surprise.image && <img src={surprise.image} alt={surprise.nom} />}

          <h2>{surprise.nom}</h2>

          <p>Taille : {surprise.taille} · Pâte : {surprise.pate}</p>
          <p>Garnitures : {surprise.garnitures.join(", ")}</p>
          <p className="surprise-prix">{surprise.prix.toFixed(3)} DT</p>

          <button type="button" onClick={ajouterAuPanier} disabled={ajoutee}>
            {ajoutee ? "✓ Ajoutée au panier" : "Ajouter au panier"}
          </button>
        </div>
      )}

    </section>
  );
}

export default SurpriseMe;
