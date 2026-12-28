// Fichier : favoris/favoris.jsx
// US15 : page des pizzas favorites du client (retirer, ajouter au panier, voir le détail).
// Hooks React
import { useEffect, useState } from "react";
// Lien interne
import { Link } from "react-router-dom";
// Styles de la page
import "./favoris.css";

// Image Neptune
import neptune from "../../assets/images/thon.png";
// Image Margherita
import margherita from "../../assets/images/Margherita.png";
// Image Pepperoni
import pepperoni from "../../assets/images/pepperoni.png";
// Image 4 Fromages
import fromages from "../../assets/images/fromage.png";

// Image correspondant à chaque identifiant de pizza
const imagesPizzas = {
  // pizza 1
  1: neptune,
  // pizza 2
  2: margherita,
  // pizza 3
  3: pepperoni,
  // pizza 4
  4: fromages,
};

// Style inline de secours : il garantit la taille même si un autre CSS interfère
// Style appliqué directement aux images :
const imageStyle = {
  // bloc
  display: "block",
  // toute la largeur...
  width: "100%",
  // ... sans dépasser 220 px
  maxWidth: "220px",
  // hauteur fixe
  height: "150px",
  // image recadrée sans déformation
  objectFit: "cover",
  // centrée avec une marge en bas
  margin: "0 auto 15px",
  // coins arrondis
  borderRadius: "12px",
  // position normale
  position: "static",
};

// Composant des favoris
function Favoris() {
  // État : liste des pizzas favorites
  const [favoris, setFavoris] = useState([]);
  // État : vrai pendant le chargement
  const [chargement, setChargement] = useState(true);

  // Charger les favoris
  // Charge les favoris depuis le serveur
  async function chargerFavoris() {
    // try : gestion des erreurs
    try {
      // Appelle GET /api/favoris...
      const response = await fetch("http://localhost:8080/api/favoris", {
        // ... en GET...
        method: "GET",
        // ... avec le cookie de session
        credentials: "include",
      });

      // Réponse en erreur...
      if (!response.ok) {
        // ... on passe dans le catch
        throw new Error("Impossible de charger les favoris");
      }

      // Lit le JSON
      const data = await response.json();

      // Enregistre les favoris en transformant chaque pizza :
      setFavoris(
        data.map((pizza) => ({
          // toutes ses informations...
          ...pizza,
          // ... id en nombre...
          id: Number(pizza.id),
          // ... prix en nombre...
          prix: Number(pizza.prix),
          // ... et son image
          image: imagesPizzas[Number(pizza.id)],
        }))
      );
    // Erreur...
    } catch (error) {
      // ... affichée dans la console
      console.error(error);
    // Dans tous les cas...
    } finally {
      // ... fin du chargement
      setChargement(false);
    }
  }

  // Effet exécuté une fois au chargement
  useEffect(() => {
    // Charge les favoris
    chargerFavoris();
  // Une seule fois
  }, []);

  // Retirer une pizza des favoris
  // Retire une pizza des favoris
  async function supprimerFavori(pizzaId) {
    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... DELETE /api/favoris/{id}...
        `http://localhost:8080/api/favoris/${pizzaId}`,
        {
          // ... en DELETE...
          method: "DELETE",
          // ... avec le cookie de session
          credentials: "include",
        }
      );

      // Réponse en erreur...
      if (!response.ok) {
        // ... on passe dans le catch
        throw new Error("Erreur lors de la suppression");
      }

      // Retire la pizza de la liste affichée
      setFavoris((anciens) => anciens.filter((pizza) => pizza.id !== pizzaId));
    // Erreur...
    } catch (error) {
      // ... message
      alert(error.message);
    }
  }

  // Ajouter une pizza au panier
  // Ajoute une pizza favorite au panier
  function ajouterAuPanier(pizza) {
    // Panier vide par défaut
    let panier = [];

    // Lit le panier du localStorage
    try {
      panier = JSON.parse(localStorage.getItem("panier") || "[]");
    // JSON invalide...
    } catch {
      // ... panier vide
      panier = [];
    }

    // Cherche si la pizza est déjà dans le panier
    const pizzaExistante = panier.find((item) => item.id === pizza.id);

    // Si oui...
    if (pizzaExistante) {
      // ... quantité + 1
      pizzaExistante.quantite += 1;
    // Sinon...
    } else {
      // ... on l'ajoute avec une quantité de 1
      panier.push({ ...pizza, quantite: 1 });
    }

    // Sauvegarde le panier
    localStorage.setItem("panier", JSON.stringify(panier));
    // Message de confirmation
    alert(pizza.nom + " ajoutée au panier !");
  }

  // Pendant le chargement...
  if (chargement) {
    // ... message
    return <p>Chargement des favoris...</p>;
  }

  // Renvoie le JSX
  return (
    <div className="favoris-container">
      {/* Titre */}
      <h1>❤️ Mes Favoris</h1>

      {/* Aucun favori : message ; sinon la liste */}
      {favoris.length === 0 ? (
        <p>Vous n'avez pas encore de favoris.</p>
      ) : (
        <div className="favoris-list">
          {/* Une carte par pizza favorite */}
          {favoris.map((pizza) => (
            <div className="favori-card" key={pizza.id}>
              {/* Image si elle existe */}
              {pizza.image && (
                <img
                  src={pizza.image}
                  alt={pizza.nom}
                  className="favori-image"
                  style={imageStyle}
                />
              )}

              {/* Nom */}
              <h2>{pizza.nom}</h2>
              {/* Description */}
              <p>{pizza.description}</p>
              {/* Prix */}
              <span>{pizza.prix.toFixed(3)} DT</span>

              {/* Lien vers le détail de la pizza */}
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

              {/* Bouton qui retire la pizza des favoris */}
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

      {/* Lien vers la page de commande */}
      <Link to="/validation-commande" className="voir-panier-btn">
        Voir mon panier
      </Link>
    </div>
  );
}

// Exporte le composant
export default Favoris;