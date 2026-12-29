// Fichier : PizzaList.jsx
// US02 : liste des pizzas du menu, avec favoris (US15), ajout au panier (US10) et « Surprise Me » (US18).
// Hooks React : état et effets
import { useState, useEffect } from "react";
// Styles de la liste
import "./PizzaList.css";
// Outils de navigation de React Router
import { Link, useLocation, useNavigate } from "react-router-dom";
// Vérification de la connexion du client et message pour les visiteurs
import { clientConnecte, MESSAGE_CONNEXION } from "../utils/session";
// Composant « Surprise Me »
import SurpriseMe from "./SurpriseMe/SurpriseMe";

// Image de la pizza Neptune
import neptune from "../assets/images/thon.png";
// Image de la Margherita
import margherita from "../assets/images/Margherita.png";
// Image de la Pepperoni
import pepperoni from "../assets/images/pepperoni.png";
// Image de la 4 Fromages
import fromages from "../assets/images/fromage.png";

// Adresse de l'API des favoris
const API_URL = "http://localhost:8080/api/favoris";

// Composant de la liste des pizzas
function PizzaList() {
  // Fonction pour changer de page
  const navigate = useNavigate();
  // Adresse actuelle
  const location = useLocation();

  // Liste des id de pizzas mises en favoris
  // État : tableau des identifiants des pizzas favorites
  const [favoris, setFavoris] = useState([]);

  // Menu de secours, utilisé tant que le serveur n'a pas répondu
  // Menu de secours affiché avant la réponse du serveur
  const pizzasParDefaut = [
    {
      // Identifiant
      id: 1,
      // Nom
      nom: "Neptune",
      // Description
      description: "Thon et fromage",
      // Prix
      prix: 18.9,
      // Image locale
      image: neptune,
    },
    {
      id: 2,
      nom: "Margherita",
      description: "Tomate et mozzarella",
      prix: 12.5,
      image: margherita,
    },
    {
      id: 3,
      nom: "Pepperoni",
      description: "Pepperoni et fromage",
      prix: 16.5,
      image: pepperoni,
    },
    {
      id: 4,
      nom: "4 Fromages",
      description: "Mélange de fromages",
      prix: 17.5,
      image: fromages,
    },
  ];

  // État : liste des pizzas affichées (d'abord le menu de secours)
  const [pizzas, setPizzas] = useState(pizzasParDefaut);
    const [recherche, setRecherche] = useState("");

  // US27 : le menu vient de la base (prix, noms et pizzas ajoutées par l'admin)
  // Effet exécuté une seule fois au chargement de la page
  useEffect(() => {
    // Fonction qui charge le menu depuis le back-end
    async function chargerMenu() {
      // try : si le serveur est éteint, on garde le menu de secours
      try {
        // Appelle GET /api/pizzas
        const response = await fetch("http://localhost:8080/api/pizzas");

        // Réponse en erreur...
        if (!response.ok) {
          // ... on garde le menu de secours
          return;
        }

        // Lit le JSON
        const data = await response.json();

        // Remplace la liste des pizzas...
        setPizzas(
          // ... en transformant chaque pizza reçue :
          data.map((p) => ({
            // identifiant
            id: p.id,
            // nom
            nom: p.nom,
            // description
            description: p.description,
            // prix converti en nombre
            prix: Number(p.prix),
            // image locale correspondante (null pour une pizza ajoutée par l'admin)
            image: pizzasParDefaut.find((d) => d.id === p.id)?.image || null,
          }))
        );
      // Erreur réseau...
      } catch (error) {
        // ... affichée dans la console
        console.error("Erreur chargement menu :", error);
      }
    }

    // Lance le chargement
    chargerMenu();
    // Désactive un avertissement ESLint sur les dépendances
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Charger les favoris depuis PostgreSQL au chargement de la page
  // Effet exécuté au chargement
  useEffect(() => {
    // Fonction qui charge les favoris du client
    async function chargerFavoris() {
      // try : gestion des erreurs réseau
      try {
        // Appelle GET /api/favoris...
        const response = await fetch(API_URL, {
          // ... en GET...
          method: "GET",
          // ... avec le cookie de session
          credentials: "include",
        });

        // Si la réponse est bonne (client connecté)...
        if (response.ok) {
          // ... lit le JSON
          const data = await response.json();

          // Accepte une liste d'id, de pizzas ou de lignes "favoris"
          // Garde seulement les identifiants des pizzas :
          setFavoris(
            // pour chaque élément reçu...
            data.map((item) =>
              // ... si c'est déjà un nombre...
              typeof item === "number"
                // ... on le garde...
                ? item
                // ... sinon on lit pizzaId, pizza_id ou id (?? = valeur suivante si null)
                : Number(item.pizzaId ?? item.pizza_id ?? item.id)
            )
          );
        }
      // Erreur réseau...
      } catch (error) {
        // ... affichée dans la console
        console.error("Erreur chargement favoris :", error);
      }
    }

    // Lance le chargement
    chargerFavoris();
  // Une seule fois au chargement
  }, []);

  // Ajouter ou retirer une pizza des favoris
  // Ajoute ou retire une pizza des favoris (clic sur le cœur)
  async function gererFavori(pizza) {
    // Vrai si la pizza est déjà en favori
    const dejaFavori = favoris.includes(pizza.id);

    // try : gestion des erreurs réseau
    try {
      // Appelle /api/favoris/{id}...
      const response = await fetch(`${API_URL}/${pizza.id}`, {
        // ... DELETE pour retirer, POST pour ajouter
        method: dejaFavori ? "DELETE" : "POST",
        // ... avec le cookie de session
        credentials: "include",
      });

      // 401 : pas connecté...
      if (response.status === 401) {
        // ... message...
        alert("Veuillez vous connecter pour gérer vos favoris.");
        // ... et arrêt
        return;
      }

      // Autre erreur...
      if (!response.ok) {
        // ... message...
        alert("Une erreur est survenue.");
        // ... et arrêt
        return;
      }

      // Si elle était en favori...
      if (dejaFavori) {
        // ... on l'enlève du tableau des favoris
        setFavoris((anciens) => anciens.filter((id) => id !== pizza.id));
        // ... et on prévient l'utilisateur
        alert(pizza.nom + " retirée des favoris !");
      // Sinon...
      } else {
        // ... on l'ajoute au tableau
        setFavoris((anciens) => [...anciens, pizza.id]);
        // ... et on prévient l'utilisateur
        alert(pizza.nom + " ajoutée aux favoris !");
      }
    // Serveur injoignable...
    } catch (error) {
      // ... erreur dans la console
      console.error("Erreur favoris :", error);
      // ... et message
      alert("Impossible de contacter le serveur.");
    }
  }

  // Ajouter une pizza au panier (réservé aux clients connectés)
  // Ajoute une pizza au panier
  async function ajouterAuPanier(pizza) {
    // Si aucun client n'est connecté...
    if (!(await clientConnecte())) {
      // ... message pour le visiteur
      alert(MESSAGE_CONNEXION);
      // ... redirection vers l'inscription, puis retour ici
      navigate("/signup", { state: { retour: location.pathname } });
      // Arrêt
      return;
    }

    // Lit le panier du localStorage ([] s'il est vide)
    const panier = JSON.parse(localStorage.getItem("panier") || "[]");

    // Cherche si cette pizza est déjà dans le panier
    const pizzaExistante = panier.find((item) => item.id === pizza.id);

    // Si oui...
    if (pizzaExistante) {
      // ... on augmente sa quantité de 1
      pizzaExistante.quantite += 1;
    // Sinon...
    } else {
      // ... on l'ajoute avec...
      panier.push({
        // ... toutes ses informations...
        ...pizza,
        // ... et une quantité de 1
        quantite: 1,
      });
    }

    // Sauvegarde le panier dans le localStorage
    localStorage.setItem("panier", JSON.stringify(panier));

    // Message de confirmation
    alert(pizza.nom + " ajoutée au panier !");
  }
  const normaliser = (texte) =>
    (texte || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();

  const pizzasFiltrees = pizzas.filter((pizza) =>
    normaliser(pizza.nom + " " + pizza.description).includes(normaliser(recherche.trim()))
  );
  // Renvoie le JSX de la page
  return (
    <div className="pizza-container">
      {/* Titre de la page */}
      <h1>Nos Pizzas</h1>
      <input
        type="search"
        className="recherche-pizza"
        placeholder="Rechercher une pizza..."
        value={recherche}
        onChange={(e) => setRecherche(e.target.value)}
      />

      {pizzasFiltrees.length === 0 && <p>Aucune pizza trouvée.</p>}
      {/* Bouton « Surprise Me », qui reçoit la liste des pizzas */}
      <SurpriseMe pizzas={pizzas} />

      {/* Grille des cartes de pizzas */}
      <div className="pizza-list">
        {/* Une carte pour chaque pizza */}
             {pizzasFiltrees.map((pizza) => {
          // Vrai si cette pizza est en favori
          const estFavori = favoris.includes(pizza.id);

          // Renvoie la carte de cette pizza (key = identifiant unique pour React)
          return (
            <div className="pizza-card" key={pizza.id}>
              {/* Image de la pizza si elle existe... */}
              {pizza.image ? (
                <img
                  src={pizza.image}
                  alt={pizza.nom}
                  className="pizza-image"
                />
              ) : (
                <div className="pizza-image pizza-sans-image">🍕</div>
              )}

              {/* Bouton Favori */}
              {/* Cœur des favoris (classe active si favori) */}
              <button
                type="button"
                className={`fav-btn ${estFavori ? "active" : ""}`}
                onClick={() => gererFavori(pizza)}
                aria-label={
                  estFavori
                    ? "Retirer des favoris"
                    : "Ajouter aux favoris"
                }
                aria-pressed={estFavori}
              >
                {/* Dessin du cœur en SVG */}
                <svg
                  className="fav-icon"
                  width="40"
                  height="40"
                  viewBox="0 0 24 24"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                >
                  <path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z" />
                </svg>
              </button>

              {/* Nom de la pizza */}
              <h2>{pizza.nom}</h2>

              {/* Description */}
              <p>{pizza.description}</p>

              {/* Prix avec 3 décimales */}
              <span className="pizza-price">{pizza.prix.toFixed(3)} DT</span>

              {/* Lien vers la page de détail /pizza/:id */}
              <Link to={`/pizza/${pizza.id}`} className="details-btn">
                Voir les détails
              </Link>

              {/* Bouton d'ajout au panier */}
              <button
                className="ajouter-panier-btn"
                onClick={() => ajouterAuPanier(pizza)}
              >
                Ajouter au panier
              </button>
            </div>
          );
        })}
      </div>

      {/* Lien vers la page de commande */}
      <Link to="/validation-commande" className="voir-panier-btn">
        Voir mon panier
      </Link>
    </div>
  );
}

// Exporte le composant
export default PizzaList;