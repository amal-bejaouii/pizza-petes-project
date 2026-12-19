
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

  // Données statiques des pizzas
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

  // Récupération des pizzas depuis la base de données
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

  // Tailles disponibles
  const [tailles, setTailles] = useState([
    { nom: "Petite", supplement: -2 },
    { nom: "Moyenne", supplement: 0 },
    { nom: "Grande", supplement: 4 }
  ]);

  // Garnitures disponibles
  const [optionsGarnitures, setOptionsGarnitures] = useState(
    [
      "Champignons",
      "Olives",
      "Poivrons",
      "Oignons",
      "Mozzarella",
      "Jambon de dinde",
      "Poulet",
      "Thon"
    ].map((nom) => ({ nom, prix: 1.5 }))
  );

  // Récupération des tailles et garnitures depuis Spring Boot
  useEffect(() => {
    fetch("http://localhost:8080/api/tailles")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => {
        if (data && data.length > 0) {
          setTailles(data);

          setTaille((actuelle) =>
            data.some((t) => t.nom === actuelle)
              ? actuelle
              : data[0].nom
          );
        }
      })
      .catch(() => {});

    fetch("http://localhost:8080/api/garnitures")
      .then((response) => (response.ok ? response.json() : null))
      .then((data) => {
        if (data) {
          setOptionsGarnitures(data);

          setGarnitures((choisies) =>
            choisies.filter((nom) =>
              data.some((g) => g.nom === nom)
            )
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

  // Calcul du prix de la taille
  const prixTaille = Number(
    tailles.find((t) => t.nom === taille)?.supplement ?? 0
  );

  // Calcul du prix de la pâte
  const prixPate = pate === "Épaisse" ? 1.5 : 0;

  // Calcul du prix des garnitures
  const prixGarnitures = garnitures.reduce(
    (somme, nom) =>
      somme +
      Number(
        optionsGarnitures.find((g) => g.nom === nom)?.prix ?? 0
      ),
    0
  );

  // Calcul du prix final
  const prixFinal = pizza
    ? pizza.prix + prixTaille + prixPate + prixGarnitures
    : 0;

  // Ajouter la pizza personnalisée au panier
  async function ajouterAuPanier() {
    // Réservé aux clients connectés
    if (!(await clientConnecte())) {
      alert(MESSAGE_CONNEXION);
      navigate("/login", {
        state: { retour: location.pathname }
      });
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

  // Pizza introuvable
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

        {/* IMAGE EN HAUT */}
        <div className={styles.imageSection}>
          {pizza.image ? (
            <img src={pizza.image} alt={pizza.nom} />
          ) : (
            <div style={{ fontSize: "120px" }}>🍕</div>
          )}
        </div>

        {/* INFORMATIONS DE LA PIZZA */}
        <div className={styles.infoSection}>

          <span className={styles.subtitle}>
            PIZZA PETE'S
          </span>

          <h1>{pizza.nom}</h1>

          <p className={styles.description}>
            {pizza.description}
          </p>

          {/* INGREDIENTS */}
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

          {/* CARACTERISTIQUES */}
          {pizza.caracteristiques.categorie && (
            <>
              <h2>Caractéristiques</h2>

              <div className={styles.characteristics}>
                <p>
                  <strong>Catégorie :</strong>
                  {pizza.caracteristiques.categorie}
                </p>

                <p>
                  <strong>Base :</strong>
                  {pizza.caracteristiques.base}
                </p>

                <p>
                  <strong>Cuisson :</strong>
                  {pizza.caracteristiques.cuisson}
                </p>
              </div>
            </>
          )}

          {/* =================================
              PERSONNALISATION ACCORDION
          ================================= */}

          <div className={styles.customisation}>

            <h2>Personnalisez votre pizza</h2>

            {/* 1. CHOISIR LA TAILLE */}

            <details className={styles.accordion}>
              <summary>
                1. Choisir la taille
              </summary>

              <div className={styles.accordionContent}>
                {tailles.map((option) => (
                  <label
                    className={styles.optionCard}
                    key={option.nom}
                  >
                    <input
                      type="radio"
                      name="taille"
                      value={option.nom}
                      checked={taille === option.nom}
                      onChange={() => setTaille(option.nom)}
                    />

                    {option.nom}

                    {Number(option.supplement) === 0
                      ? " (Prix de base)"
                      : ` (${Number(option.supplement) > 0 ? "+" : "-"}${Math.abs(
                          Number(option.supplement)
                        ).toFixed(3)} DT)`
                    }
                  </label>
                ))}
              </div>
            </details>

            {/* 2. CHOISIR LA PATE */}

            <details className={styles.accordion}>
              <summary>
                2. Choisir la pâte
              </summary>

              <div className={styles.accordionContent}>
                {["Fine", "Épaisse"].map((option) => (
                  <label
                    className={styles.optionCard}
                    key={option}
                  >
                    <input
                      type="radio"
                      name="pate"
                      value={option}
                      checked={pate === option}
                      onChange={() => setPate(option)}
                    />

                    {option}

                    {option === "Épaisse" && " (+1.500 DT)"}
                  </label>
                ))}
              </div>
            </details>

            {/* 3. AJOUTER DES GARNITURES */}

            <details className={styles.accordion}>
              <summary>
                3. Ajouter des garnitures
              </summary>

              <div className={styles.accordionContent}>
                {optionsGarnitures.map((option) => (
                  <label
                    className={styles.garnitureCard}
                    key={option.nom}
                  >
                    <input
                      type="checkbox"
                      checked={garnitures.includes(option.nom)}
                      onChange={() => modifierGarniture(option.nom)}
                    />

                    {option.nom} (+
                    {Number(option.prix).toFixed(3)} DT)
                  </label>
                ))}
              </div>
            </details>

          </div>

          {/* PRIX FINAL */}

          <div className={styles.price}>
            Prix de base : {pizza.prix.toFixed(3)} DT
            <br />
            Prix final : {prixFinal.toFixed(3)} DT
          </div>

          {/* AJOUTER AU PANIER */}

          <button
            type="button"
            onClick={ajouterAuPanier}
            className={styles.addCartBtn}
          >
            Ajouter au panier
          </button>

          {/* RETOUR AUX PIZZAS */}

          <Link to="/#menu" className={styles.backBtn}>
            ← Retour aux pizzas
          </Link>

        </div>
      </div>
    </div>
  );
}

export default PizzaDetails;
