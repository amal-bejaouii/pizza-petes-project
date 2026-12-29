// Fichier : PizzaList.jsx
// US02 : liste des pizzas du menu, avec favoris (US15), ajout au panier (US10) et « Surprise Me » (US18).
// Nouveau design : filtres par catégorie, tri, cartes animées, notification et compteur du panier.
// Hooks React : état, effets et référence
import { useState, useEffect, useRef } from "react";
// Styles de la liste
import "./PizzaList.css";
// Outils de navigation de React Router
import { Link, useLocation, useNavigate } from "react-router-dom";
// Vérification de la connexion du client et message pour les visiteurs
import { clientConnecte, MESSAGE_CONNEXION } from "../utils/session";
// Composant « Surprise Me »
import SurpriseMe from "./SurpriseMe/SurpriseMe";
// Images, catégories et badges des pizzas
import { infosPizza, normaliser, CATEGORIES } from "./imagesPizzas";

// Adresse de l'API des favoris
const API_URL = "http://localhost:8080/api/favoris";

// Menu de secours, utilisé tant que le serveur n'a pas répondu
const PIZZAS_PAR_DEFAUT = [
  // Pizza 1
  { id: 1, nom: "Neptune", description: "Thon et fromage", prix: 18.9 },
  // Pizza 2
  { id: 2, nom: "Margherita", description: "Tomate et mozzarella", prix: 12.5 },
  // Pizza 3
  { id: 3, nom: "Pepperoni", description: "Pepperoni et fromage", prix: 16.5 },
  // Pizza 4
  { id: 4, nom: "4 Fromages", description: "Mélange de fromages", prix: 17.5 },
  // Nouvelle pizza 5
  { id: 5, nom: "Végétarienne", description: "Poivrons, champignons, oignons rouges, olives et mozzarella", prix: 15.5 },
  // Nouvelle pizza 6
  { id: 6, nom: "Poulet BBQ", description: "Poulet grillé, sauce barbecue, oignons rouges et mozzarella", prix: 19.5 },
  // Nouvelle pizza 7
  { id: 7, nom: "Tunisienne", description: "Merguez, harissa, œuf, olives noires et mozzarella", prix: 18.5 },
];

// Ingrédients qui flottent en arrière-plan (décor animé)
const DECOR = ["🍅", "🌿", "🧀", "🫒", "🌶️", "🍄", "🧅", "🍕", "🥚", "🌿", "🍅", "🧀", "🌶️", "🍕"];
// Nombre de petites lumières qui montent (effet « braises du four »)
const NB_BRAISES = 16;

// Ajoute à une pizza ses infos d'affichage (image, catégories, badge)
function avecInfos(pizza) {
  // Copie de la pizza + infos trouvées par nom ou par id
  return { ...pizza, ...infosPizza(pizza.id, pizza.nom) };
}

// Lit le nombre total d'articles dans le panier du localStorage
function compterPanier() {
  // try : le localStorage peut contenir un texte illisible
  try {
    // Panier lu ([] s'il est vide)
    const panier = JSON.parse(localStorage.getItem("panier") || "[]");
    // Somme des quantités
    return panier.reduce((total, article) => total + (Number(article.quantite) || 0), 0);
  // Texte illisible...
  } catch {
    // ... on compte 0
    return 0;
  }
}

// Composant de la liste des pizzas
function PizzaList() {
  // Fonction pour changer de page
  const navigate = useNavigate();
  // Adresse actuelle
  const location = useLocation();

  // État : tableau des identifiants des pizzas favorites
  const [favoris, setFavoris] = useState([]);
  // État : liste des pizzas affichées (d'abord le menu de secours)
  const [pizzas, setPizzas] = useState(() => PIZZAS_PAR_DEFAUT.map(avecInfos));
  // État : texte de la recherche
  const [recherche, setRecherche] = useState("");
  // État : catégorie choisie dans les filtres
  const [categorie, setCategorie] = useState("Toutes");
  // État : ordre de tri choisi
  const [tri, setTri] = useState("defaut");
  // État : notification affichée en bas de l'écran (null = aucune)
  const [toast, setToast] = useState(null);
  // État : id de la pizza qui vient d'être ajoutée (animation du bouton)
  const [dernierAjout, setDernierAjout] = useState(null);
  // État : id du cœur qui vient d'être cliqué (animation du cœur)
  const [coeurAnime, setCoeurAnime] = useState(null);
  // État : nombre d'articles dans le panier
  const [nbPanier, setNbPanier] = useState(compterPanier);
  // État : vrai pendant l'animation du compteur du panier
  const [bump, setBump] = useState(false);
  // Référence vers le minuteur de la notification
  const minuteurToast = useRef(null);
  // Compteur des notifications (clé unique pour rejouer l'animation)
  const numeroToast = useRef(0);

  // US27 : le menu vient de la base (prix, noms et pizzas ajoutées par l'admin)
  useEffect(() => {
    // Fonction qui charge le menu depuis le back-end
    async function chargerMenu() {
      // try : si le serveur est éteint, on garde le menu de secours
      try {
        // Appelle GET /api/pizzas
        const response = await fetch("http://localhost:8080/api/pizzas");
        // Réponse en erreur : on garde le menu de secours
        if (!response.ok) return;
        // Lit le JSON
        const data = await response.json();
        // Remplace la liste par celle de la base, avec les infos d'affichage
        setPizzas(
          // Chaque pizza reçue...
          data.map((p) =>
            // ... avec son id, son nom, sa description, son prix en nombre et ses infos
            avecInfos({ id: p.id, nom: p.nom, description: p.description, prix: Number(p.prix) })
          )
        );
      // Erreur réseau...
      } catch (error) {
        // ... affichée dans la console
        console.error("Erreur chargement menu :", error);
      }
    }
    // Lance le chargement
    chargerMenu();
  // Une seule fois au chargement
  }, []);

  // Charge les favoris du client au chargement de la page
  useEffect(() => {
    // Fonction qui charge les favoris
    async function chargerFavoris() {
      // try : gestion des erreurs réseau
      try {
        // Appelle GET /api/favoris avec le cookie de session
        const response = await fetch(API_URL, { method: "GET", credentials: "include" });
        // Si le client est connecté...
        if (response.ok) {
          // ... lit le JSON
          const data = await response.json();
          // Garde seulement les identifiants des pizzas (nombre, pizzaId, pizza_id ou id)
          setFavoris(
            data.map((item) =>
              typeof item === "number" ? item : Number(item.pizzaId ?? item.pizza_id ?? item.id)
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

  // Arrête le minuteur de la notification quand on quitte la page
  useEffect(() => () => clearTimeout(minuteurToast.current), []);

  // Affiche une notification pendant 2,5 secondes
  function afficherToast(message, type = "succes") {
    // Annule la notification précédente
    clearTimeout(minuteurToast.current);
    // Nouveau numéro de notification
    numeroToast.current += 1;
    // Affiche la nouvelle (la clé force l'animation à rejouer)
    setToast({ message, type, cle: numeroToast.current });
    // La cache après 2,5 secondes
    minuteurToast.current = setTimeout(() => setToast(null), 2500);
  }

  // Ajoute ou retire une pizza des favoris (clic sur le cœur)
  async function gererFavori(pizza) {
    // Vrai si la pizza est déjà en favori
    const dejaFavori = favoris.includes(pizza.id);
    // try : gestion des erreurs réseau
    try {
      // Appelle /api/favoris/{id} : DELETE pour retirer, POST pour ajouter
      const response = await fetch(`${API_URL}/${pizza.id}`, {
        method: dejaFavori ? "DELETE" : "POST",
        credentials: "include",
      });
      // 401 : pas connecté
      if (response.status === 401) {
        afficherToast("Veuillez vous connecter pour gérer vos favoris.", "erreur");
        return;
      }
      // Autre erreur
      if (!response.ok) {
        afficherToast("Une erreur est survenue.", "erreur");
        return;
      }
      // Lance l'animation du cœur
      setCoeurAnime(pizza.id);
      // Si elle était en favori...
      if (dejaFavori) {
        // ... on l'enlève du tableau
        setFavoris((anciens) => anciens.filter((id) => id !== pizza.id));
        afficherToast(pizza.nom + " retirée des favoris");
      // Sinon...
      } else {
        // ... on l'ajoute au tableau
        setFavoris((anciens) => [...anciens, pizza.id]);
        afficherToast(pizza.nom + " ajoutée aux favoris ❤");
      }
    // Serveur injoignable...
    } catch (error) {
      // ... erreur dans la console et message
      console.error("Erreur favoris :", error);
      afficherToast("Impossible de contacter le serveur.", "erreur");
    }
  }

  // Ajoute une pizza au panier (réservé aux clients connectés)
  async function ajouterAuPanier(pizza) {
    // Si aucun client n'est connecté...
    if (!(await clientConnecte())) {
      // ... message pour le visiteur
      alert(MESSAGE_CONNEXION);
      // ... redirection vers l'inscription, puis retour ici
      navigate("/signup", { state: { retour: location.pathname } });
      return;
    }

    // Lit le panier du localStorage ([] s'il est vide)
    const panier = JSON.parse(localStorage.getItem("panier") || "[]");
    // Cherche si cette pizza est déjà dans le panier
    const pizzaExistante = panier.find((item) => item.id === pizza.id);

    // Si oui, on augmente sa quantité de 1
    if (pizzaExistante) {
      pizzaExistante.quantite += 1;
    // Sinon, on l'ajoute avec une quantité de 1 (sans les infos d'affichage)
    } else {
      panier.push({
        id: pizza.id,
        nom: pizza.nom,
        description: pizza.description,
        prix: pizza.prix,
        image: pizza.image,
        quantite: 1,
      });
    }

    // Sauvegarde le panier dans le localStorage
    localStorage.setItem("panier", JSON.stringify(panier));
    // Met à jour le compteur et lance son animation
    setNbPanier(compterPanier());
    setBump(true);
    // Le bouton affiche « Ajoutée ✓ » pendant un moment
    setDernierAjout(pizza.id);
    setTimeout(() => setDernierAjout((id) => (id === pizza.id ? null : id)), 1400);
    // Notification de confirmation
    afficherToast(pizza.nom + " ajoutée au panier 🛒");
  }

  // Pizzas qui correspondent à la recherche et à la catégorie
  const pizzasFiltrees = pizzas
    // Filtre de la recherche (sans accents ni majuscules)
    .filter((pizza) =>
      normaliser(pizza.nom + " " + pizza.description).includes(normaliser(recherche))
    )
    // Filtre de la catégorie (« Toutes » garde tout)
    .filter((pizza) => categorie === "Toutes" || pizza.categories.includes(categorie))
    // Copie avant le tri (sort modifie le tableau)
    .slice()
    // Tri choisi
    .sort((a, b) => {
      if (tri === "prix-asc") return a.prix - b.prix;
      if (tri === "prix-desc") return b.prix - a.prix;
      if (tri === "nom") return a.nom.localeCompare(b.nom);
      // Ordre du menu
      return a.id - b.id;
    });

  // Renvoie le JSX de la page
  return (
    <div className="pizza-container">
      {/* Arrière-plan animé : 3 photos sombres qui se remplacent en fondu en zoomant lentement */}
      <div className="fond-anime" aria-hidden="true">
        <div className="fond-photo fond-1"></div>
        <div className="fond-photo fond-2"></div>
        <div className="fond-photo fond-3"></div>
      </div>

      {/* Arrière-plan animé : vapeur chaude qui monte, comme d'une pizza qui sort du four */}
      <div className="vapeur" aria-hidden="true">
        {Array.from({ length: 6 }, (_, i) => (
          <span key={i} style={{ "--i": i }}></span>
        ))}
      </div>

      {/* Arrière-plan animé : braises lumineuses qui montent du four */}
      <div className="braises" aria-hidden="true">
        {Array.from({ length: NB_BRAISES }, (_, i) => (
          // --t : taille (0 à 4), --d : durée en plus (0 à 6), pour que chaque braise soit différente
          <span key={i} style={{ "--i": i, "--t": (i * 7) % 5, "--d": (i * 3) % 7 }}></span>
        ))}
      </div>

      {/* Arrière-plan animé : ingrédients qui flottent en se balançant */}
      <div className="decor" aria-hidden="true">
        {DECOR.map((emoji, i) => (
          // --t : taille (0 à 3), --d : durée en plus (0 à 4)
          <span key={i} style={{ "--i": i, "--t": (i * 5) % 4, "--d": (i * 3) % 5 }}>{emoji}</span>
        ))}
      </div>

      {/* En-tête de la page */}
      <header className="menu-hero">
        {/* Petite pizza qui tourne */}
        <span className="hero-pizza" aria-hidden="true">🍕</span>
        {/* Titre avec reflet animé */}
        <h1>Nos Pizzas</h1>
        {/* Sous-titre */}
        <p className="hero-sous-titre">Pâte fraîche, cuites au four, livrées chaudes chez vous</p>
      </header>

      {/* Barre d'outils : recherche, filtres et tri */}
      <div className="menu-outils">
        {/* Champ de recherche avec loupe */}
        <div className="recherche-wrap">
          <span className="loupe" aria-hidden="true">🔍</span>
          <input
            type="search"
            className="recherche-pizza"
            placeholder="Rechercher une pizza ou un ingrédient..."
            value={recherche}
            onChange={(e) => setRecherche(e.target.value)}
          />
        </div>

        {/* Boutons des catégories */}
        <div className="filtres" role="group" aria-label="Catégories">
          {CATEGORIES.map((c) => (
            <button
              key={c}
              type="button"
              className={`filtre ${categorie === c ? "actif" : ""}`}
              onClick={() => setCategorie(c)}
              aria-pressed={categorie === c}
            >
              {c}
            </button>
          ))}
        </div>

        {/* Ligne : nombre de résultats + tri */}
        <div className="menu-ligne">
          {/* Nombre de pizzas affichées */}
          <span className="compteur-resultats">
            {pizzasFiltrees.length} pizza{pizzasFiltrees.length > 1 ? "s" : ""}
          </span>
          {/* Liste déroulante du tri */}
          <select className="tri" value={tri} onChange={(e) => setTri(e.target.value)} aria-label="Trier">
            <option value="defaut">Trier : menu</option>
            <option value="prix-asc">Prix croissant</option>
            <option value="prix-desc">Prix décroissant</option>
            <option value="nom">Nom (A → Z)</option>
          </select>
        </div>
      </div>

      {/* Bouton « Surprise Me », qui reçoit la liste des pizzas */}
      <SurpriseMe pizzas={pizzas} />

      {/* Message si aucune pizza ne correspond */}
      {pizzasFiltrees.length === 0 && (
        <div className="aucun-resultat">
          <span aria-hidden="true">🍕</span>
          <p>Aucune pizza trouvée.</p>
        </div>
      )}

      {/* Grille des cartes (la clé rejoue l'animation à chaque filtre ou tri) */}
      <div className="pizza-list" key={categorie + tri}>
        {pizzasFiltrees.map((pizza, index) => {
          // Vrai si cette pizza est en favori
          const estFavori = favoris.includes(pizza.id);
          // Vrai si elle vient d'être ajoutée au panier
          const ajoutee = dernierAjout === pizza.id;

          // Carte de la pizza (--i décale l'apparition de chaque carte)
          return (
            <article className="pizza-card" key={pizza.id} style={{ "--i": index }}>
              {/* Badge (Nouveau, Populaire...) */}
              {pizza.badge && (
                <span className={`badge badge-${normaliser(pizza.badge).replace(/[^a-z]/g, "")}`}>
                  {pizza.badge}
                </span>
              )}

              {/* Cœur des favoris (classe active si favori, pop pendant l'animation) */}
              <button
                type="button"
                className={`fav-btn ${estFavori ? "active" : ""} ${coeurAnime === pizza.id ? "pop" : ""}`}
                onClick={() => gererFavori(pizza)}
                onAnimationEnd={() => setCoeurAnime(null)}
                aria-label={estFavori ? "Retirer des favoris" : "Ajouter aux favoris"}
                aria-pressed={estFavori}
              >
                <svg className="fav-icon" width="26" height="26" viewBox="0 0 24 24" strokeLinecap="round" strokeLinejoin="round">
                  <path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z" />
                </svg>
              </button>

              {/* Image : clic pour voir le détail */}
              <Link to={`/pizza/${pizza.id}`} className="pizza-visuel" aria-label={`Voir ${pizza.nom}`}>
                {/* Halo doré derrière la pizza */}
                <span className="halo" aria-hidden="true"></span>
                {/* Image si elle existe, sinon un emoji */}
                {pizza.image ? (
                  <img src={pizza.image} alt={pizza.nom} className="pizza-image" loading="lazy" />
                ) : (
                  <span className="pizza-image pizza-sans-image">🍕</span>
                )}
              </Link>

              {/* Texte de la carte */}
              <div className="pizza-corps">
                {/* Nom */}
                <h2>{pizza.nom}</h2>
                {/* Description */}
                <p className="pizza-description">{pizza.description}</p>
                {/* Étiquettes des catégories */}
                {pizza.categories.length > 0 && (
                  <div className="tags">
                    {pizza.categories.map((c) => (
                      <span key={c} className="tag">{c}</span>
                    ))}
                  </div>
                )}
              </div>

              {/* Bas de la carte : prix et boutons */}
              <div className="pizza-pied">
                {/* Prix avec 3 décimales */}
                <span className="pizza-price">
                  <small>à partir de</small>
                  {pizza.prix.toFixed(3)} DT
                </span>
                {/* Boutons */}
                <div className="pizza-actions">
                  {/* Lien vers la page de détail */}
                  <Link to={`/pizza/${pizza.id}`} className="details-btn">Détails</Link>
                  {/* Bouton d'ajout au panier */}
                  <button
                    type="button"
                    className={`ajouter-panier-btn ${ajoutee ? "ajoutee" : ""}`}
                    onClick={() => ajouterAuPanier(pizza)}
                  >
                    {ajoutee ? "Ajoutée ✓" : "Ajouter 🛒"}
                  </button>
                </div>
              </div>
            </article>
          );
        })}
      </div>

      {/* Bouton flottant du panier avec le nombre d'articles */}
      <Link to="/validation-commande" className="voir-panier-btn">
        <span aria-hidden="true">🛒</span> Voir mon panier
        {nbPanier > 0 && (
          <span className={`panier-compteur ${bump ? "bump" : ""}`} onAnimationEnd={() => setBump(false)}>
            {nbPanier}
          </span>
        )}
      </Link>

      {/* Notification (toast) */}
      {toast && (
        <div key={toast.cle} className={`toast toast-${toast.type}`} role="status">
          {toast.message}
        </div>
      )}
    </div>
  );
}

// Exporte le composant
export default PizzaList;
