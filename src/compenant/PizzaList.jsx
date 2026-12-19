import { useState, useEffect } from "react";
import "./PizzaList.css";
import { Link, useLocation, useNavigate } from "react-router-dom";
import { clientConnecte, MESSAGE_CONNEXION } from "../utils/session";
import SurpriseMe from "./SurpriseMe/SurpriseMe";

import neptune from "../assets/images/thon.png";
import margherita from "../assets/images/Margherita.png";
import pepperoni from "../assets/images/pepperoni.png";
import fromages from "../assets/images/fromage.png";

const API_URL = "http://localhost:8080/api/favoris";

function PizzaList() {
  const navigate = useNavigate();
  const location = useLocation();

  // Liste des id de pizzas mises en favoris
  const [favoris, setFavoris] = useState([]);

  // Menu de secours, utilisé tant que le serveur n'a pas répondu
  const pizzasParDefaut = [
    {
      id: 1,
      nom: "Neptune",
      description: "Thon et fromage",
      prix: 18.9,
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

  const [pizzas, setPizzas] = useState(pizzasParDefaut);

  // US27 : le menu vient de la base (prix, noms et pizzas ajoutées par l'admin)
  useEffect(() => {
    async function chargerMenu() {
      try {
        const response = await fetch("http://localhost:8080/api/pizzas");

        if (!response.ok) {
          return;
        }

        const data = await response.json();

        setPizzas(
          data.map((p) => ({
            id: p.id,
            nom: p.nom,
            description: p.description,
            prix: Number(p.prix),
            image: pizzasParDefaut.find((d) => d.id === p.id)?.image || null,
          }))
        );
      } catch (error) {
        console.error("Erreur chargement menu :", error);
      }
    }

    chargerMenu();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Charger les favoris depuis PostgreSQL au chargement de la page
  useEffect(() => {
    async function chargerFavoris() {
      try {
        const response = await fetch(API_URL, {
          method: "GET",
          credentials: "include",
        });

        if (response.ok) {
          const data = await response.json();

          // Accepte une liste d'id, de pizzas ou de lignes "favoris"
          setFavoris(
            data.map((item) =>
              typeof item === "number"
                ? item
                : Number(item.pizzaId ?? item.pizza_id ?? item.id)
            )
          );
        }
      } catch (error) {
        console.error("Erreur chargement favoris :", error);
      }
    }

    chargerFavoris();
  }, []);

  // Ajouter ou retirer une pizza des favoris
  async function gererFavori(pizza) {
    const dejaFavori = favoris.includes(pizza.id);

    try {
      const response = await fetch(`${API_URL}/${pizza.id}`, {
        method: dejaFavori ? "DELETE" : "POST",
        credentials: "include",
      });

      if (response.status === 401) {
        alert("Veuillez vous connecter pour gérer vos favoris.");
        return;
      }

      if (!response.ok) {
        alert("Une erreur est survenue.");
        return;
      }

      if (dejaFavori) {
        setFavoris((anciens) => anciens.filter((id) => id !== pizza.id));
        alert(pizza.nom + " retirée des favoris !");
      } else {
        setFavoris((anciens) => [...anciens, pizza.id]);
        alert(pizza.nom + " ajoutée aux favoris !");
      }
    } catch (error) {
      console.error("Erreur favoris :", error);
      alert("Impossible de contacter le serveur.");
    }
  }

  // Ajouter une pizza au panier (réservé aux clients connectés)
  async function ajouterAuPanier(pizza) {
    if (!(await clientConnecte())) {
      alert(MESSAGE_CONNEXION);
      navigate("/signup", { state: { retour: location.pathname } });
      return;
    }

    const panier = JSON.parse(localStorage.getItem("panier") || "[]");

    const pizzaExistante = panier.find((item) => item.id === pizza.id);

    if (pizzaExistante) {
      pizzaExistante.quantite += 1;
    } else {
      panier.push({
        ...pizza,
        quantite: 1,
      });
    }

    localStorage.setItem("panier", JSON.stringify(panier));

    alert(pizza.nom + " ajoutée au panier !");
  }

  return (
    <div className="pizza-container">

      <h1>Nos Pizzas</h1>

      <SurpriseMe pizzas={pizzas} />

      <div className="pizza-list">
        {pizzas.map((pizza) => {
          const estFavori = favoris.includes(pizza.id);

          return (
            <div className="pizza-card" key={pizza.id}>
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

              <h2>{pizza.nom}</h2>

              <p>{pizza.description}</p>

              <span className="pizza-price">{pizza.prix.toFixed(3)} DT</span>

              <Link to={`/pizza/${pizza.id}`} className="details-btn">
                Voir les détails
              </Link>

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

      <Link to="/validation-commande" className="voir-panier-btn">
        Voir mon panier
      </Link>
    </div>
  );
}

export default PizzaList;