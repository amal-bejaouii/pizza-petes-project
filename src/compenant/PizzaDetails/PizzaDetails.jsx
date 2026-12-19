
import { useParams, Link, useNavigate, useLocation } from "react-router-dom";
import { clientConnecte, MESSAGE_CONNEXION } from "../../utils/session";
import { useEffect, useState } from "react";
import styles from "./PizzaDetails.module.css";

import neptune from "../../assets/images/thon.png";
import margherita from "../../assets/images/Margherita.png";
import pepperoni from "../../assets/images/pepperoni.png";
import fromages from "../../assets/images/fromage.png";

function PizzaDetails() {

  const { id } = useParams();
  const navigate = useNavigate();
  const location = useLocation();

  // Choix de personnalisation
  const [taille, setTaille] = useState("Moyenne");
  const [pate, setPate] = useState("Fine");
  const [garnitures, setGarnitures] = useState([]);

  const pizzas = [
    {
      id: 1,
      nom: "Neptune",
      description: "Thon et fromage",
      prix: 18.900,
      image: neptune,
      ingredients: [
        "Sauce tomate",
        "Thon",
        "Mozzarella",
        "Olives",
        "Origan"
      ],
      caracteristiques: {
        categorie: "Pizza classique",
        taille: "Moyenne",
        base: "Sauce tomate",
        cuisson: "Four traditionnel"
      }
    },
    {
      id: 2,
      nom: "Margherita",
      description: "Tomate et mozzarella",
      prix: 12.500,
      image: margherita,
      ingredients: [
        "Sauce tomate",
        "Mozzarella",
        "Basilic",
        "Huile d'olive"
      ],
      caracteristiques: {
        categorie: "Pizza végétarienne",
        taille: "Moyenne",
        base: "Sauce tomate",
        cuisson: "Four traditionnel"
      }
    },
    {
      id: 3,
      nom: "Pepperoni",
      description: "Pepperoni et fromage",
      prix: 16.500,
      image: pepperoni,
      ingredients: [
        "Sauce tomate",
        "Pepperoni",
        "Mozzarella",
        "Origan"
      ],
      caracteristiques: {
        categorie: "Pizza classique",
        taille: "Moyenne",
        base: "Sauce tomate",
        cuisson: "Four traditionnel"
      }
    },
    {
      id: 4,
      nom: "4 Fromages",
      description: "Mélange de fromages",
      prix: 17.500,
      image: fromages,
      ingredients: [
        "Mozzarella",
        "Gorgonzola",
        "Parmesan",
        "Emmental",
        "Crème fraîche"
      ],
      caracteristiques: {
        categorie: "Pizza végétarienne",
        taille: "Moyenne",
        base: "Crème fraîche",
        cuisson: "Four traditionnel"
      }
    }
  ];

  // US27 : prix, nom et description viennent de la base de données
  const [pizzasApi, setPizzasApi] = useState(null);

  useEffect(() => {
    fetch("http://localhost:8080/api/pizzas")
      .then((response) => (response.ok ? response.json() : null))
      .then(setPizzasApi)
      .catch(() => {});
  }, []);

  const pizzaStatique = pizzas.find((p) => p.id === Number(id));
  const pizzaApi = pizzasApi?.find((p) => p.id === Number(id));

  // Une pizza supprimée par l'administrateur n'existe plus
  const pizza =
    pizzasApi && !pizzaApi
      ? undefined
      : pizzaStatique || pizzaApi
        ? {
            image: null,
            ingredients: [],
            caracteristiques: {},
            ...pizzaStatique,
            ...(pizzaApi && {
              nom: pizzaApi.nom,
              description: pizzaApi.description,
              prix: Number(pizzaApi.prix)
            })
          }
        : undefined;

  // US28 : tailles et garnitures (noms et prix) gérés par l'administrateur.
  // Valeurs de secours utilisées tant que le serveur n'a pas répondu.
  const [tailles, setTailles] = useState([
    { nom: "Petite", supplement: -2 },
    { nom: "Moyenne", supplement: 0 },
    { nom: "Grande", supplement: 4 }
  ]);

  const [optionsGarnitures, setOptionsGarnitures] = useState(
    ["Champignons", "Olives", "Poivrons", "Oignons",
     "Mozzarella", "Jambon de dinde", "Poulet", "Thon"]
      .map((nom) => ({ nom, prix: 1.5 }))
  );

  useEffect(() => {
    fetch("http://localhost:8080/api/tailles")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => {
        if (data && data.length > 0) {
          setTailles(data);
          // Si la taille choisie n'existe plus, prendre la première
          setTaille((actuelle) =>
            data.some((t) => t.nom === actuelle) ? actuelle : data[0].nom
          );
        }
      })
      .catch(() => {});

    fetch("http://localhost:8080/api/garnitures")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => {
        if (data) {
          setOptionsGarnitures(data);
          // Retirer les garnitures supprimées entre-temps
          setGarnitures((choisies) =>
            choisies.filter((nom) => data.some((g) => g.nom === nom))
          );
        }
      })
      .catch(() => {});
  }, []);

  // Ajouter ou retirer une garniture
  function modifierGarniture(nom) {
    setGarnitures((anciennes) =>
      anciennes.includes(nom)
        ? anciennes.filter((g) => g !== nom)
        : [...anciennes, nom]
    );
  }

  // Calcul du prix final
  const prixTaille = Number(
    tailles.find((t) => t.nom === taille)?.supplement ?? 0
  );

  const prixPate = pate === "Épaisse" ? 1.5 : 0;

  const prixGarnitures = garnitures.reduce(
    (somme, nom) =>
      somme + Number(optionsGarnitures.find((g) => g.nom === nom)?.prix ?? 0),
    0
  );

  const prixFinal =
    pizza
      ? pizza.prix + prixTaille + prixPate + prixGarnitures
      : 0;

  // Ajouter la pizza personnalisée au panier
  async function ajouterAuPanier() {
    // Réservé aux clients connectés
    if (!(await clientConnecte())) {
      alert(MESSAGE_CONNEXION);
      navigate("/login", { state: { retour: location.pathname } });
      return;
    }


    const nouvelArticle = {
      cartId: `${pizza.id}-${Date.now()}`,
      id: pizza.id,
      nom: pizza.nom,
      prix: Number(prixFinal.toFixed(3)),
      quantite: 1,
      taille: taille,
      pate: pate,
      garnitures: [...garnitures]
    };

    let panier = [];

    try {
      panier = JSON.parse(
        localStorage.getItem("panier") || "[]"
      );

      if (!Array.isArray(panier)) {
        panier = [];
      }
    } catch {
      panier = [];
    }

    panier.push(nouvelArticle);

    localStorage.setItem(
      "panier",
      JSON.stringify(panier)
    );

    alert("Pizza ajoutée au panier avec succès !");
    navigate("/validation-commande");
  }

  if (!pizza) {
    return (
      <div className={styles.notFound}>
        <h1>Pizza introuvable !</h1>
        <Link to="/">Retour à l'accueil</Link>
      </div>
    );
  }

  return (
    <div className={styles.detailsPage}>
      <div className={styles.detailsContainer}>

        {/* Image */}
        <div className={styles.imageSection}>
          {pizza.image ? <img src={pizza.image} alt={pizza.nom} /> : <div style={{ fontSize: "120px" }}>🍕</div>}
        </div>

        {/* Informations */}
        <div className={styles.infoSection}>

          <span className={styles.subtitle}>
            PIZZA PETE'S
          </span>

          <h1>{pizza.nom}</h1>

          <p className={styles.description}>
            {pizza.description}
          </p>

          {pizza.ingredients.length > 0 && (
            <>
              <h2>Nos ingrédients</h2>

              <ul className={styles.ingredientsList}>
                {pizza.ingredients.map((ingredient, index) => (
                  <li key={index}>{ingredient}</li>
                ))}
              </ul>
            </>
          )}

          {pizza.caracteristiques.categorie && (
            <>
              <h2>Caractéristiques</h2>

              <div className={styles.characteristics}>
                <p><strong>Catégorie :</strong> {pizza.caracteristiques.categorie}</p>
                <p><strong>Base :</strong> {pizza.caracteristiques.base}</p>
                <p><strong>Cuisson :</strong> {pizza.caracteristiques.cuisson}</p>
              </div>
            </>
          )}

          {/* Personnalisation */}
          <div style={{ marginTop: "25px" }}>

            <h2>Personnalisez votre pizza</h2>

            {/* Taille */}
            <h3>1. Choisir la taille</h3>

            {tailles.map((option) => (
              <label className={styles.optionCard}
                key={option.nom}
                style={{ display: "block", margin: "10px 0" }}
              >
                <input
                  type="radio"
                  name="taille"
                  value={option.nom}
                  checked={taille === option.nom}
                  onChange={() => setTaille(option.nom)}
                />
                {" "}{option.nom}
                {Number(option.supplement) === 0
                  ? " (Prix de base)"
                  : ` (${Number(option.supplement) > 0 ? "+" : "-"}${Math.abs(Number(option.supplement)).toFixed(3)} DT)`}
              </label>
            ))}

            {/* Pâte */}
            <h3>2. Choisir la pâte</h3>

            {["Fine", "Épaisse"].map((option) => (
              <label  className={styles.optionCard}
                key={option}
                style={{ display: "block", margin: "10px 0" }}
              >
                <input 
                  type="radio"
                  name="pate"
                  value={option}
                  checked={pate === option}
                  onChange={() => setPate(option)}
                />
                {" "}{option}
                {option === "Épaisse" && " (+1.500 DT)"}
              </label>
            ))}

            {/* Garnitures */}
            <h3>3. Ajouter des garnitures</h3>

            {optionsGarnitures.map((option) => (
              <label className={styles.garnitureCard}
                key={option.nom}
                style={{ display: "block", margin: "10px 0" }}
              >
                <input
                  type="checkbox"
                  checked={garnitures.includes(option.nom)}
                  onChange={() => modifierGarniture(option.nom)}
                />
                {" "}{option.nom} (+{Number(option.prix).toFixed(3)} DT)
              </label>
            ))}

          </div>

          {/* Prix final */}
          <div className={styles.price}>
            Prix de base : {pizza.prix.toFixed(3)} DT
            <br />
            Prix final : {prixFinal.toFixed(3)} DT
          </div>

          {/* Ajouter au panier */}
          <button
            type="button"
            onClick={ajouterAuPanier}
            style={{
              padding: "12px 24px",
              marginTop: "15px",
              backgroundColor: "#d35400",
              color: "white",
              border: "none",
              borderRadius: "8px",
              cursor: "pointer",
              fontWeight: "bold"
            }}
          >
            Ajouter au panier
          </button>

          <br /><br />

          <Link to="/#menu" className={styles.backBtn}>
            ← Retour aux pizzas
          </Link>

        </div>
      </div>
    </div>
  );
}

export default PizzaDetails;
