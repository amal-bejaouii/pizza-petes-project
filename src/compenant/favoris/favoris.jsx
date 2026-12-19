import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import "./favoris.css";

import neptune from "../../assets/images/thon.png";
import margherita from "../../assets/images/Margherita.png";
import pepperoni from "../../assets/images/pepperoni.png";
import fromages from "../../assets/images/fromage.png";

const imagesPizzas = {
  1: neptune,
  2: margherita,
  3: pepperoni,
  4: fromages,
};

// Style inline de secours : il garantit la taille même si un autre CSS interfère
const imageStyle = {
  display: "block",
  width: "100%",
  maxWidth: "220px",
  height: "150px",
  objectFit: "cover",
  margin: "0 auto 15px",
  borderRadius: "12px",
  position: "static",
};

function Favoris() {
  const [favoris, setFavoris] = useState([]);
  const [chargement, setChargement] = useState(true);

  // Charger les favoris
  async function chargerFavoris() {
    try {
      const response = await fetch("http://localhost:8080/api/favoris", {
        method: "GET",
        credentials: "include",
      });

      if (!response.ok) {
        throw new Error("Impossible de charger les favoris");
      }

      const data = await response.json();

      setFavoris(
        data.map((pizza) => ({
          ...pizza,
          id: Number(pizza.id),
          prix: Number(pizza.prix),
          image: imagesPizzas[Number(pizza.id)],
        }))
      );
    } catch (error) {
      console.error(error);
    } finally {
      setChargement(false);
    }
  }

  useEffect(() => {
    chargerFavoris();
  }, []);

  // Retirer une pizza des favoris
  async function supprimerFavori(pizzaId) {
    try {
      const response = await fetch(
        `http://localhost:8080/api/favoris/${pizzaId}`,
        {
          method: "DELETE",
          credentials: "include",
        }
      );

      if (!response.ok) {
        throw new Error("Erreur lors de la suppression");
      }

      setFavoris((anciens) => anciens.filter((pizza) => pizza.id !== pizzaId));
    } catch (error) {
      alert(error.message);
    }
  }

  // Ajouter une pizza au panier
  function ajouterAuPanier(pizza) {
    let panier = [];

    try {
      panier = JSON.parse(localStorage.getItem("panier") || "[]");
    } catch {
      panier = [];
    }

    const pizzaExistante = panier.find((item) => item.id === pizza.id);

    if (pizzaExistante) {
      pizzaExistante.quantite += 1;
    } else {
      panier.push({ ...pizza, quantite: 1 });
    }

    localStorage.setItem("panier", JSON.stringify(panier));
    alert(pizza.nom + " ajoutée au panier !");
  }

  if (chargement) {
    return <p>Chargement des favoris...</p>;
  }

  return (
    <div className="favoris-container">
      <h1>❤️ Mes Favoris</h1>

      {favoris.length === 0 ? (
        <p>Vous n'avez pas encore de favoris.</p>
      ) : (
        <div className="favoris-list">
          {favoris.map((pizza) => (
            <div className="favori-card" key={pizza.id}>
              {pizza.image && (
                <img
                  src={pizza.image}
                  alt={pizza.nom}
                  className="favori-image"
                  style={imageStyle}
                />
              )}

              <h2>{pizza.nom}</h2>
              <p>{pizza.description}</p>
              <span>{pizza.prix.toFixed(3)} DT</span>

              <Link to={`/pizza/${pizza.id}`} className="details-btn">
                Voir les détails
              </Link>

              <button
                className="ajouter-panier-btn"
                onClick={() => ajouterAuPanier(pizza)}
              >
                Ajouter au panier
              </button>

              <button
                className="retirer-favori-btn"
                onClick={() => supprimerFavori(pizza.id)}
              >
                ♡ Retirer des favoris
              </button>
            </div>
          ))}
        </div>
      )}

      <Link to="/validation-commande" className="voir-panier-btn">
        Voir mon panier
      </Link>
    </div>
  );
}

export default Favoris;