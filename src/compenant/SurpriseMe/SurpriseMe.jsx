// Fichier : SurpriseMe/SurpriseMe.jsx
// US18 : génère une pizza au hasard et permet de l'ajouter au panier.
// Hooks React
import { useEffect, useState } from "react";
// Styles du composant
import "./SurpriseMe.css";
// Outils de navigation
import { useLocation, useNavigate } from "react-router-dom";
// Vérification de la connexion du client
import { clientConnecte, MESSAGE_CONNEXION } from "../../utils/session";

// Même pâte que la personnalisation (et le Backend)
// Pâtes possibles et leur supplément en DT
const PATES = { "Fine": 0, "Épaisse": 1.5 };

// US28 : tailles et garnitures de secours, remplacées par celles de la base
// Tailles utilisées si le serveur ne répond pas
const TAILLES_PAR_DEFAUT = [
  // Petite : 2 DT de moins
  { nom: "Petite", supplement: -2 },
  // Moyenne : prix normal
  { nom: "Moyenne", supplement: 0 },
  // Grande : 4 DT de plus
  { nom: "Grande", supplement: 4 }
];

// Garnitures utilisées si le serveur ne répond pas
const GARNITURES_PAR_DEFAUT = [
  // Noms des garnitures...
  "Champignons", "Olives", "Poivrons", "Oignons",
  // ... (suite)
  "Mozzarella", "Jambon de dinde", "Poulet", "Thon"
// Chaque nom devient un objet { nom, prix: 1.5 }
].map((nom) => ({ nom, prix: 1.5 }));

// Renvoie un élément au hasard d'une liste
function auHasard(liste) {
  // Math.random() donne un nombre entre 0 et 1 ; on le multiplie par la taille de la liste
  return liste[Math.floor(Math.random() * liste.length)];
}

// US18 (T26) : générer une pizza aléatoire
// Fabrique une pizza surprise
function genererPizza(pizzas, tailles, garnituresDispo) {
  // Pizza de base au hasard
  const base = auHasard(pizzas);
  // Taille au hasard
  const taille = auHasard(tailles);
  // Pâte au hasard (Fine ou Épaisse)
  const pate = auHasard(Object.keys(PATES));

  // Une ou deux garnitures différentes
  // Copie des garnitures disponibles
  const restantes = [...garnituresDispo];
  // Garnitures tirées
  const choisies = [];
  // Nombre de garnitures à tirer :
  const nombre = Math.min(
    // 1 ou 2 au hasard...
    1 + Math.floor(Math.random() * 2),
    // ... sans dépasser le nombre disponible
    restantes.length
  );

  // Répète « nombre » fois :
  for (let i = 0; i < nombre; i++) {
    // position au hasard dans les garnitures restantes
    const index = Math.floor(Math.random() * restantes.length);
    // splice retire la garniture choisie (pas de doublon) et on l'ajoute aux choisies
    choisies.push(...restantes.splice(index, 1));
  }

  // Prix de la surprise :
  const prix =
    // prix de base + supplément de taille + supplément de pâte...
    base.prix + Number(taille.supplement) + PATES[pate] +
    // ... + somme des prix des garnitures
    choisies.reduce((somme, g) => somme + Number(g.prix), 0);

  // Renvoie l'objet pizza surprise :
  return {
    // identifiant de la pizza de base
    id: base.id,
    // nom
    nom: base.nom,
    // image
    image: base.image,
    // prix arrondi à 3 décimales
    prix: Number(prix.toFixed(3)),
    // nom de la taille
    taille: taille.nom,
    // pâte
    pate,
    // noms des garnitures
    garnitures: choisies.map((g) => g.nom)
  };
}

// Composant ; reçoit la liste des pizzas du menu en props
function SurpriseMe({ pizzas }) {
  // Fonction pour changer de page
  const navigate = useNavigate();
  // Adresse actuelle
  const location = useLocation();

  // État : la pizza surprise affichée (null au départ)
  const [surprise, setSurprise] = useState(null);
  // État : vrai quand la surprise a été ajoutée au panier
  const [ajoutee, setAjoutee] = useState(false);
  // État : tailles disponibles
  const [tailles, setTailles] = useState(TAILLES_PAR_DEFAUT);
  // État : garnitures disponibles
  const [garnituresDispo, setGarnituresDispo] = useState(GARNITURES_PAR_DEFAUT);

  // US28 : tailles et garnitures gérées par l'administrateur
  // Effet exécuté une fois au chargement
  useEffect(() => {
    // Charge les tailles depuis le back-end
    fetch("http://localhost:8080/api/tailles")
      // Si la réponse est bonne on lit le JSON, sinon null
      .then((response) => (response.ok ? response.json() : null))
      // Si la liste n'est pas vide, on remplace les tailles de secours
      .then((data) => data && data.length > 0 && setTailles(data))
      // En cas d'erreur, on garde les tailles de secours
      .catch(() => {});

    // Charge les garnitures
    fetch("http://localhost:8080/api/garnitures")
      // Lit le JSON si la réponse est bonne
      .then((response) => (response.ok ? response.json() : null))
      // Remplace les garnitures de secours
      .then((data) => data && data.length > 0 && setGarnituresDispo(data))
      // En cas d'erreur, on garde celles de secours
      .catch(() => {});
  // Une seule fois au chargement
  }, []);

  // Appelée au clic sur « Surprise Me »
  function surprendre() {
    // Génère et affiche une nouvelle surprise
    setSurprise(genererPizza(pizzas, tailles, garnituresDispo));
    // Le bouton d'ajout redevient actif
    setAjoutee(false);
  }

  // US18 (T27) : ajouter la pizza surprise au panier
  // Ajoute la surprise au panier
  async function ajouterAuPanier() {
    // Réservé aux clients connectés
    // Si aucun client n'est connecté...
    if (!(await clientConnecte())) {
      // ... message
      alert(MESSAGE_CONNEXION);
      // ... redirection vers la connexion puis retour ici
      navigate("/login", { state: { retour: location.pathname } });
      // Arrêt
      return;
    }

    // Panier vide par défaut
    let panier = [];

    // try : le JSON pourrait être abîmé
    try {
      // Lit le panier du localStorage
      panier = JSON.parse(localStorage.getItem("panier") || "[]");
      // Si ce n'est pas un tableau, on repart d'un panier vide
      if (!Array.isArray(panier)) panier = [];
    // JSON invalide...
    } catch {
      // ... panier vide
      panier = [];
    }

    // Copie de la surprise avec une quantité de 1
    const article = { ...surprise, quantite: 1 };
    // On n'enregistre pas l'image dans le panier
    delete article.image;

    // Ajoute l'article avec un identifiant unique (id + heure)
    panier.push({ ...article, cartId: `${surprise.id}-${Date.now()}` });
    // Sauvegarde le panier
    localStorage.setItem("panier", JSON.stringify(panier));
    // Désactive le bouton d'ajout
    setAjoutee(true);
  }

  // Renvoie le JSX
  return (
    <section className="surprise">

      {/* US18 (T25) : bouton Surprise Me */}
      {/* Bouton qui lance la génération */}
      <button type="button" className="surprise-btn" onClick={surprendre}>
        🎲 Surprise Me
      </button>

      {/* US18 (T27) : afficher le résultat */}
      {/* Affiche la carte seulement si une surprise existe */}
      {surprise && (
        <div className="surprise-carte" aria-live="polite">
          {/* Image de la pizza si elle existe */}
          {surprise.image && <img src={surprise.image} alt={surprise.nom} />}

          {/* Nom */}
          <h2>{surprise.nom}</h2>

          {/* Taille et pâte */}
          <p>Taille : {surprise.taille} · Pâte : {surprise.pate}</p>
          {/* Garnitures séparées par des virgules */}
          <p>Garnitures : {surprise.garnitures.join(", ")}</p>
          {/* Prix */}
          <p className="surprise-prix">{surprise.prix.toFixed(3)} DT</p>

          {/* Bouton d'ajout (désactivé une fois ajoutée) */}
          <button type="button" onClick={ajouterAuPanier} disabled={ajoutee}>
            {ajoutee ? "✓ Ajoutée au panier" : "Ajouter au panier"}
          </button>
        </div>
      )}

    </section>
  );
}

// Exporte le composant
export default SurpriseMe;
