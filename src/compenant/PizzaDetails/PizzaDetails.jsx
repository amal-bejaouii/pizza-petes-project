// Fichier : PizzaDetails/PizzaDetails.jsx
// US03 : détail d'une pizza ; US08 : personnalisation (taille, pâte, garnitures) et calcul du prix.

// useParams lit l'id dans l'adresse /pizza/:id ; Link, navigate et location pour la navigation
import { useParams, Link, useNavigate, useLocation } from "react-router-dom";
// Vérification de la connexion du client
import { clientConnecte, MESSAGE_CONNEXION } from "../../utils/session";
// Hooks React
import { useEffect, useState } from "react";
// Styles du composant (CSS module)
import styles from "./PizzaDetails.module.css";

// Image Neptune
import neptune from "../../assets/images/thon.png";
// Image Margherita
import margherita from "../../assets/images/Margherita.png";
// Image Pepperoni
import pepperoni from "../../assets/images/pepperoni.png";
// Image 4 Fromages
import fromages from "../../assets/images/fromage.png";
// Images des pizzas trouvées par nom ou par id (nouvelles pizzas comprises)
import { imagePizza } from "../imagesPizzas";

// Composant de la page de détail
function PizzaDetails() {
  // Identifiant de la pizza pris dans l'adresse
  const { id } = useParams();
  // Fonction pour changer de page
  const navigate = useNavigate();
  // Adresse actuelle
  const location = useLocation();

  // Choix de personnalisation
  // État : taille choisie (Moyenne par défaut)
  const [taille, setTaille] = useState("Moyenne");
  // État : pâte choisie (Fine par défaut)
  const [pate, setPate] = useState("Fine");
  // État : garnitures cochées
  const [garnitures, setGarnitures] = useState([]);

  // Données statiques des pizzas
  // Informations fixes de chaque pizza (ingrédients et caractéristiques)
  const pizzas = [
    {
      // Identifiant
      id: 1,
      // Nom
      nom: "Neptune",
      // Description
      description: "Thon et fromage",
      // Prix
      prix: 18.900,
      // Image
      image: neptune,
      // Liste des ingrédients
      ingredients: [
        "Sauce tomate",
        "Thon",
        "Mozzarella",
        "Olives",
        "Origan"
      ],
      // Caractéristiques affichées
      caracteristiques: {
        // Catégorie
        categorie: "Pizza classique",
        // Taille de base
        taille: "Moyenne",
        // Base de la pizza
        base: "Sauce tomate",
        // Mode de cuisson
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
    },
    // Nouvelle pizza : reconnue par son nom (son id dépend de la base)
    {
      id: "vegetarienne",
      nom: "Végétarienne",
      description: "Poivrons, champignons, oignons rouges, olives et mozzarella",
      prix: 15.500,
      image: imagePizza(null, "Végétarienne"),
      ingredients: [
        "Sauce tomate",
        "Poivrons tricolores",
        "Champignons",
        "Oignons rouges",
        "Olives noires",
        "Mozzarella",
        "Basilic"
      ],
      caracteristiques: {
        categorie: "Pizza végétarienne",
        taille: "Moyenne",
        base: "Sauce tomate",
        cuisson: "Four traditionnel"
      }
    },
    // Nouvelle pizza : reconnue par son nom
    {
      id: "poulet-bbq",
      nom: "Poulet BBQ",
      description: "Poulet grillé, sauce barbecue, oignons rouges et mozzarella",
      prix: 19.500,
      image: imagePizza(null, "Poulet BBQ"),
      ingredients: [
        "Sauce barbecue",
        "Poulet grillé",
        "Oignons rouges",
        "Mozzarella",
        "Persil"
      ],
      caracteristiques: {
        categorie: "Pizza gourmande",
        taille: "Moyenne",
        base: "Sauce barbecue",
        cuisson: "Four traditionnel"
      }
    },
    // Nouvelle pizza : reconnue par son nom
    {
      id: "tunisienne",
      nom: "Tunisienne",
      description: "Merguez, harissa, œuf, olives noires et mozzarella",
      prix: 18.500,
      image: imagePizza(null, "Tunisienne"),
      ingredients: [
        "Sauce tomate à la harissa",
        "Merguez",
        "Œuf",
        "Olives noires",
        "Mozzarella",
        "Basilic"
      ],
      caracteristiques: {
        categorie: "Pizza épicée",
        taille: "Moyenne",
        base: "Sauce tomate pimentée",
        cuisson: "Four traditionnel"
      }
    }
  ];

  // Récupération des pizzas depuis la base de données
  // État : pizzas reçues du back-end (null tant qu'elles ne sont pas chargées)
  const [pizzasApi, setPizzasApi] = useState(null);

  // Effet exécuté une fois au chargement
  useEffect(() => {
    // Appelle GET /api/pizzas
    fetch("http://localhost:8080/api/pizzas")
      // Lit le JSON si la réponse est bonne
      .then((response) => (response.ok ? response.json() : null))
      // Enregistre la liste dans l'état
      .then(setPizzasApi)
      // En cas d'erreur, on garde les données statiques
      .catch(() => {});
  // Une seule fois
  }, []);

  // Pizza de la base avec cet id (?. si la liste n'est pas encore chargée)
  const pizzaApi = pizzasApi?.find((p) => p.id === Number(id));
  // Pizza des données fixes : même id, sinon même nom que dans la base (nouvelles pizzas)
  const pizzaStatique =
    pizzas.find((p) => p.id === Number(id)) ||
    (pizzaApi && pizzas.find((p) => p.nom.toLowerCase() === String(pizzaApi.nom).toLowerCase()));

  // Une pizza supprimée par l'administrateur n'existe plus
  // Pizza à afficher :
  const pizza =
    // si la base est chargée mais ne contient plus cette pizza...
    pizzasApi && !pizzaApi
      // ... elle n'existe plus ;
      ? undefined
      // sinon, si on a une des deux versions...
      : pizzaStatique || pizzaApi
        // ... on construit un objet :
        ? {
            // image trouvée par id ou par nom (null pour une pizza ajoutée par l'admin)
            image: imagePizza(id, pizzaApi?.nom),
            // aucun ingrédient par défaut
            ingredients: [],
            // aucune caractéristique par défaut
            caracteristiques: {},
            // puis les données fixes...
            ...pizzaStatique,
            // ... puis, si elle existe, les données de la base (prioritaires) :
            ...(pizzaApi && {
              // nom
              nom: pizzaApi.nom,
              // description
              description: pizzaApi.description,
              // prix converti en nombre
              prix: Number(pizzaApi.prix)
            })
          }
        // aucune version : pizza introuvable
        : undefined;

  // Tailles disponibles
  // État : tailles disponibles (valeurs de secours)
  const [tailles, setTailles] = useState([
    // Petite : -2 DT
    { nom: "Petite", supplement: -2 },
    // Moyenne : prix de base
    { nom: "Moyenne", supplement: 0 },
    // Grande : +4 DT
    { nom: "Grande", supplement: 4 }
  ]);

  // Garnitures disponibles
  // État : garnitures disponibles (valeurs de secours)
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
    // Chaque nom devient un objet avec un prix de 1,5 DT
    ].map((nom) => ({ nom, prix: 1.5 }))
  );

  // Récupération des tailles et garnitures depuis Spring Boot
  // Effet exécuté une fois au chargement
  useEffect(() => {
    // Appelle GET /api/tailles
    fetch("http://localhost:8080/api/tailles")
      // Lit le JSON si la réponse est bonne
      .then((response) => (response.ok ? response.json() : null))
      // Puis, avec les données reçues :
      .then((data) => {
        // si la liste n'est pas vide...
        if (data && data.length > 0) {
          // ... on remplace les tailles de secours
          setTailles(data);

          // Garde la taille choisie si elle existe encore...
          setTaille((actuelle) =>
            // ... (on la cherche dans la nouvelle liste)
            data.some((t) => t.nom === actuelle)
              // ... sinon...
              ? actuelle
              // ... on prend la première taille
              : data[0].nom
          );
        }
      })
      // Erreur : on garde les valeurs de secours
      .catch(() => {});

    // Appelle GET /api/garnitures
    fetch("http://localhost:8080/api/garnitures")
      // Lit le JSON si la réponse est bonne
      .then((response) => (response.ok ? response.json() : null))
      // Puis, avec les données reçues :
      .then((data) => {
        // si on a des données...
        if (data) {
          // ... on remplace les garnitures de secours
          setOptionsGarnitures(data);

          // Retire des choix les garnitures qui n'existent plus
          setGarnitures((choisies) =>
            choisies.filter((nom) =>
              data.some((g) => g.nom === nom)
            )
          );
        }
      })
      // Erreur : on garde les valeurs de secours
      .catch(() => {});
  // Une seule fois
  }, []);

  // Ajouter ou retirer une garniture
  // Coche ou décoche une garniture
  function modifierGarniture(nom) {
    // Nouvel état calculé à partir de l'ancien :
    setGarnitures((anciennes) =>
      // si elle était cochée...
      anciennes.includes(nom)
        // ... on la retire
        ? anciennes.filter((g) => g !== nom)
        // ... sinon on l'ajoute
        : [...anciennes, nom]
    );
  }

  // Calcul du prix de la taille
  // Supplément de la taille choisie...
  const prixTaille = Number(
    // ... (0 si la taille n'est pas trouvée)
    tailles.find((t) => t.nom === taille)?.supplement ?? 0
  );

  // Calcul du prix de la pâte
  // Supplément de la pâte : 1,5 DT pour la pâte épaisse
  const prixPate = pate === "Épaisse" ? 1.5 : 0;

  // Calcul du prix des garnitures
  // Somme des prix des garnitures cochées :
  const prixGarnitures = garnitures.reduce(
    // pour chaque garniture...
    (somme, nom) =>
      // ... on ajoute à la somme...
      somme +
      // ... son prix...
      Number(
        // ... trouvé dans la liste (0 si absent)
        optionsGarnitures.find((g) => g.nom === nom)?.prix ?? 0
      ),
    // La somme commence à 0
    0
  );

  // Calcul du prix final
  // Prix final affiché :
  const prixFinal = pizza
    // prix de base + taille + pâte + garnitures
    ? pizza.prix + prixTaille + prixPate + prixGarnitures
    // 0 si la pizza n'existe pas
    : 0;

  // Ajouter la pizza personnalisée au panier
  // Ajoute la pizza personnalisée au panier
  async function ajouterAuPanier() {
    // Réservé aux clients connectés
    // Si aucun client n'est connecté...
    if (!(await clientConnecte())) {
      // ... message
      alert(MESSAGE_CONNEXION);
      // ... redirection vers la connexion...
      navigate("/login", {
        // ... puis retour sur cette page
        state: { retour: location.pathname }
      });
      // Arrêt
      return;
    }

    // Article à ajouter :
    const nouvelArticle = {
      // identifiant unique dans le panier (une même pizza peut avoir plusieurs personnalisations)
      cartId: `${pizza.id}-${Date.now()}`,
      // identifiant de la pizza
      id: pizza.id,
      // nom
      nom: pizza.nom,
      // prix final arrondi à 3 décimales
      prix: Number(prixFinal.toFixed(3)),
      // quantité de départ
      quantite: 1,
      // taille choisie
      taille: taille,
      // pâte choisie
      pate: pate,
      // copie des garnitures choisies
      garnitures: [...garnitures]
    };

    // Panier vide par défaut
    let panier = [];

    // try : le JSON pourrait être abîmé
    try {
      // Lit le panier...
      panier = JSON.parse(
        // ... dans le localStorage
        localStorage.getItem("panier") || "[]"
      );

      // Si ce n'est pas un tableau...
      if (!Array.isArray(panier)) {
        // ... on repart d'un panier vide
        panier = [];
      }
    // JSON invalide...
    } catch {
      // ... panier vide
      panier = [];
    }

    // Ajoute l'article
    panier.push(nouvelArticle);

    // Sauvegarde le panier...
    localStorage.setItem(
      // ... clé panier...
      "panier",
      // ... en JSON
      JSON.stringify(panier)
    );

    // Message de confirmation
    alert("Pizza ajoutée au panier avec succès !");
    // Va à la page de commande
    navigate("/validation-commande");
  }

  // Pizza introuvable
  // Si la pizza n'existe pas...
  if (!pizza) {
    // ... on affiche un message
    return (
      <div className={styles.notFound}>
        {/* Titre d'erreur */}
        <h1>Pizza introuvable !</h1>
        {/* Lien vers l'accueil */}
        <Link to="/">Retour à l'accueil</Link>
      </div>
    );
  }

  // Sinon, la page complète
  return (
    <div className={styles.detailsPage}>
      {/* Conteneur principal */}
      <div className={styles.detailsContainer}>

        {/* IMAGE EN HAUT */}
        {/* Zone de l'image */}
        <div className={styles.imageSection}>
          {/* Image si elle existe, sinon un emoji */}
          {pizza.image ? (
            <img
              src={pizza.image}
              alt={pizza.nom}
              // Dessin SVG (nouvelles pizzas) : affiché en entier, qui tourne doucement
              className={String(pizza.image).includes("svg") ? styles.dessin : undefined}
            />
          ) : (
            <div style={{ fontSize: "120px" }}>🍕</div>
          )}
        </div>

        {/* INFORMATIONS DE LA PIZZA */}
        {/* Zone des informations */}
        <div className={styles.infoSection}>

          {/* Petit titre */}
          <span className={styles.subtitle}>
            PIZZA PETE'S
          </span>

          {/* Nom de la pizza */}
          <h1>{pizza.nom}</h1>

          {/* Description */}
          <p className={styles.description}>
            {pizza.description}
          </p>

          {/* INGREDIENTS */}
          {/* Ingrédients, seulement s'il y en a */}
          {pizza.ingredients.length > 0 && (
            <>
              {/* Titre */}
              <h2>Nos ingrédients</h2>

              {/* Liste à puces */}
              <ul className={styles.ingredientsList}>
                {/* Un élément par ingrédient */}
                {pizza.ingredients.map((ingredient, index) => (
                  <li key={index}>{ingredient}</li>
                ))}
              </ul>
            </>
          )}

          {/* CARACTERISTIQUES */}
          {/* Caractéristiques, seulement s'il y en a */}
          {pizza.caracteristiques.categorie && (
            <>
              {/* Titre */}
              <h2>Caractéristiques</h2>

              {/* Bloc des caractéristiques */}
              <div className={styles.characteristics}>
                {/* Catégorie */}
                <p>
                  <strong>Catégorie :</strong>
                  {pizza.caracteristiques.categorie}
                </p>

                {/* Base */}
                <p>
                  <strong>Base :</strong>
                  {pizza.caracteristiques.base}
                </p>

                {/* Cuisson */}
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

          {/* Bloc de personnalisation */}
          <div className={styles.customisation}>

            {/* Titre */}
            <h2>Personnalisez votre pizza</h2>

            {/* 1. CHOISIR LA TAILLE */}

            {/* Accordéon 1 : la taille (details s'ouvre au clic) */}
            <details className={styles.accordion}>
              {/* Titre de l'accordéon */}
              <summary>
                1. Choisir la taille
              </summary>

              {/* Contenu */}
              <div className={styles.accordionContent}>
                {/* Une case radio par taille */}
                {tailles.map((option) => (
                  <label
                    className={styles.optionCard}
                    key={option.nom}
                  >
                    {/* Bouton radio (une seule taille possible) */}
                    <input
                      type="radio"
                      name="taille"
                      value={option.nom}
                      checked={taille === option.nom}
                      onChange={() => setTaille(option.nom)}
                    />

                    {/* Nom de la taille */}
                    {option.nom}

                    {/* Supplément : « Prix de base » si 0, sinon +x ou -x DT */}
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

            {/* Accordéon 2 : la pâte */}
            <details className={styles.accordion}>
              {/* Titre */}
              <summary>
                2. Choisir la pâte
              </summary>

              {/* Contenu */}
              <div className={styles.accordionContent}>
                {/* Deux choix : Fine ou Épaisse */}
                {["Fine", "Épaisse"].map((option) => (
                  <label
                    className={styles.optionCard}
                    key={option}
                  >
                    {/* Bouton radio */}
                    <input
                      type="radio"
                      name="pate"
                      value={option}
                      checked={pate === option}
                      onChange={() => setPate(option)}
                    />

                    {/* Nom de la pâte */}
                    {option}

                    {/* Supplément affiché seulement pour la pâte épaisse */}
                    {option === "Épaisse" && " (+1.500 DT)"}
                  </label>
                ))}
              </div>
            </details>

            {/* 3. AJOUTER DES GARNITURES */}

            {/* Accordéon 3 : les garnitures */}
            <details className={styles.accordion}>
              {/* Titre */}
              <summary>
                3. Ajouter des garnitures
              </summary>

              {/* Contenu */}
              <div className={styles.accordionContent}>
                {/* Une case à cocher par garniture */}
                {optionsGarnitures.map((option) => (
                  <label
                    className={styles.garnitureCard}
                    key={option.nom}
                  >
                    {/* Case à cocher (plusieurs choix possibles) */}
                    <input
                      type="checkbox"
                      checked={garnitures.includes(option.nom)}
                      onChange={() => modifierGarniture(option.nom)}
                    />

                    {/* Nom et prix de la garniture */}
                    {option.nom} (+
                    {Number(option.prix).toFixed(3)} DT)
                  </label>
                ))}
              </div>
            </details>

          </div>

          {/* PRIX FINAL */}

          {/* Bloc des prix */}
          <div className={styles.price}>
            {/* Prix de base */}
            Prix de base : {pizza.prix.toFixed(3)} DT
            <br />
            {/* Prix final recalculé à chaque choix */}
            Prix final : {prixFinal.toFixed(3)} DT
          </div>

          {/* AJOUTER AU PANIER */}

          {/* Bouton d'ajout au panier */}
          <button
            type="button"
            onClick={ajouterAuPanier}
            className={styles.addCartBtn}
          >
            Ajouter au panier
          </button>

          {/* RETOUR AUX PIZZAS */}

          {/* Lien de retour au menu */}
          <Link to="/#menu" className={styles.backBtn}>
            ← Retour aux pizzas
          </Link>

        </div>
      </div>
    </div>
  );
}

// Exporte le composant
export default PizzaDetails;
