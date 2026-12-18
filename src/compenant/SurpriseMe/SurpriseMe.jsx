import { useEffect, useState } from "react";
import "./SurpriseMe.css";
import { useLocation, useNavigate } from "react-router-dom";
import { clientConnecte, MESSAGE_CONNEXION } from "../../utils/session";

// Même pâte que la personnalisation (et le Backend)
const PATES = { "Fine": 0, "Épaisse": 1.5 };

// US28 : tailles et garnitures de secours, remplacées par celles de la base
const TAILLES_PAR_DEFAUT = [
  { nom: "Petite", supplement: -2 },
  { nom: "Moyenne", supplement: 0 },
  { nom: "Grande", supplement: 4 }
];

const GARNITURES_PAR_DEFAUT = [
  "Champignons", "Olives", "Poivrons", "Oignons",
  "Mozzarella", "Jambon de dinde", "Poulet", "Thon"
].map((nom) => ({ nom, prix: 1.5 }));

function auHasard(liste) {
  return liste[Math.floor(Math.random() * liste.length)];
}

// US18 (T26) : générer une pizza aléatoire
function genererPizza(pizzas, tailles, garnituresDispo) {
  const base = auHasard(pizzas);
  const taille = auHasard(tailles);
  const pate = auHasard(Object.keys(PATES));

  // Une ou deux garnitures différentes
  const restantes = [...garnituresDispo];
  const choisies = [];
  const nombre = Math.min(
    1 + Math.floor(Math.random() * 2),
    restantes.length
  );

  for (let i = 0; i < nombre; i++) {
    const index = Math.floor(Math.random() * restantes.length);
    choisies.push(...restantes.splice(index, 1));
  }

  const prix =
    base.prix + Number(taille.supplement) + PATES[pate] +
    choisies.reduce((somme, g) => somme + Number(g.prix), 0);

  return {
    id: base.id,
    nom: base.nom,
    image: base.image,
    prix: Number(prix.toFixed(3)),
    taille: taille.nom,
    pate,
    garnitures: choisies.map((g) => g.nom)
  };
}

function SurpriseMe({ pizzas }) {
  const navigate = useNavigate();
  const location = useLocation();

  const [surprise, setSurprise] = useState(null);
  const [ajoutee, setAjoutee] = useState(false);
  const [tailles, setTailles] = useState(TAILLES_PAR_DEFAUT);
  const [garnituresDispo, setGarnituresDispo] = useState(GARNITURES_PAR_DEFAUT);

  // US28 : tailles et garnitures gérées par l'administrateur
  useEffect(() => {
    fetch("http://localhost:8080/api/tailles")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => data && data.length > 0 && setTailles(data))
      .catch(() => {});

    fetch("http://localhost:8080/api/garnitures")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => data && data.length > 0 && setGarnituresDispo(data))
      .catch(() => {});
  }, []);

  function surprendre() {
    setSurprise(genererPizza(pizzas, tailles, garnituresDispo));
    setAjoutee(false);
  }

  // US18 (T27) : ajouter la pizza surprise au panier
  async function ajouterAuPanier() {
    // Réservé aux clients connectés
    if (!(await clientConnecte())) {
      alert(MESSAGE_CONNEXION);
      navigate("/login", { state: { retour: location.pathname } });
      return;
    }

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
