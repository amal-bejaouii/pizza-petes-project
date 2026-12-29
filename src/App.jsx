// Fichier : App.jsx
// Composant principal du site : déclare toutes les pages (routes) et gère la page de commande.

// Styles globaux du site
import "./App.css";
// Hooks React : useEffect (action au chargement) et useState (variable d'état)
import { useEffect, useState } from "react";

// Importe depuis utils/session :
import {
  // la fonction qui vérifie si un client est connecté
  clientConnecte,
  // le message affiché aux visiteurs
  MESSAGE_CONNEXION
} from "./utils/session";

// Page historique des commandes (US14)
import HistoriqueCommandes from "./compenant/HistoriqueCommandes/HistoriqueCommandes";
// Page des favoris (US15)
import Favoris from "./compenant/favoris/favoris";
// Page de suivi de commande (US17)
import SuiviCommande from "./compenant/SuiviCommande/SuiviCommande";
// En-tête du site
import Header from "./compenant/header/header";
// Contenu de la page d'accueil (US01)
import Accueil from "./compenant/accueil/accueil";
// Pied de page
import Footer from "./compenant/footer/footer";
// Page de détail et personnalisation d'une pizza (US03, US08)
import PizzaDetails from "./compenant/PizzaDetails/PizzaDetails";
// Page d'inscription (US04)
import Signup from "./compenant/signup/signup";
// Page de connexion (US05)
import Login from "./compenant/Login/Login";
// Liste des pizzas du menu (US02)
import PizzaList from "./compenant/PizzaList";
// Espace personnel du client (US06)
import EspacePersonnel from "./compenant/EspacePersonnel/EspacePersonnel";
// Page de validation de la commande (US13)
import ValidationCommande from "./compenant/ValidationCommande/ValidationCommande";

// Connexion du livreur (US19)
import LoginLivreur from "./compenant/livreur/LoginLivreur";
// Espace du livreur
import EspaceLivreur from "./compenant/livreur/espacelivreur";
// Liste des missions du livreur (US20)
import MissionsLivreur from "./compenant/livreur/MissionsLivreur";
// Détail d'une livraison (US21 à US24)
import DetailLivraison from "./compenant/livreur/DetailLivraison";

// Connexion de l'administrateur (US25)
import LoginAdmin from "./compenant/Admin/LoginAdmin";
// Tableau de bord de l'administrateur
import EspaceAdmin from "./compenant/Admin/EspaceAdmin";
// Gestion des pizzas (US27)
import GestionPizzas from "./compenant/Admin/GestionPizzas";
// Gestion des tailles et garnitures (US28)
import GestionParametres from "./compenant/Admin/GestionParametres";
// Gestion des comptes (US26)
import GestionUtilisateurs from "./compenant/Admin/GestionUtilisateurs";
// Gestion des commandes (US29, US30)
import GestionCommandes from "./compenant/Admin/GestionCommandes";
// Statistiques (US31)
import Statistiques from "./compenant/Admin/Statistiques";

// Outils de React Router :
import {
  // Routes : conteneur de toutes les routes
  Routes,
  // Route : une page associée à une adresse
  Route,
  // useNavigate : changer de page depuis le code
  useNavigate,
  // useLocation : lire l'adresse actuelle et les données passées
  useLocation
} from "react-router-dom";

// Page d'accueil
// Composant de la page d'accueil
function HomePage() {
  // Renvoie le HTML (JSX) de la page
  return (
    <div className="app">
      {/* Grande bannière d'accueil */}
      <section className="hero">
        {/* Voile sombre sur l'image de fond */}
        <div className="hero-overlay"></div>
        {/* En-tête avec le logo et le menu */}
        <Header />
        {/* Texte de présentation et boutons */}
        <Accueil />
      </section>
      {/* Pied de page */}
      <Footer />
    </div>
  );
}

// Page menu
// Composant de la page menu
function MenuPage() {
  // Renvoie le JSX de la page
  return (
    <div className="app">
      {/* En-tête */}
      <Header />
      {/* Liste des pizzas */}
      <PizzaList />
      {/* Pied de page */}
      <Footer />
    </div>
  );
}

// Page commande
// Composant de la page de commande
function CommandePage() {
  // Fonction pour changer de page
  const navigate = useNavigate();
  // Informations sur la page actuelle
  const location = useLocation();

  // Récupérer les informations du client
  // Client transmis par la page précédente (?. évite une erreur s'il n'y a rien)
  const utilisateur = location.state?.utilisateur;

  // Panier en état React, initialisé depuis le localStorage
  const [panier, setPanier] = useState(() => {
    // try : le JSON pourrait être abîmé
    try {
      // Transforme le texte JSON en tableau...
      return JSON.parse(
        // ... lu dans le localStorage ([] si vide)
        localStorage.getItem("panier") || "[]"
      );
    // JSON invalide...
    } catch {
      // ... panier vide
      return [];
    }
  });

  // Résultat de la commande (null tant qu'elle n'est pas validée)
  const [confirmation, setConfirmation] = useState(null);

  // Vérifier la connexion
  // Exécuté une fois à l'arrivée sur la page
  useEffect(() => {
    // Fonction asynchrone de vérification
    async function verifierConnexion() {
      // Si aucun client n'est connecté...
      if (!(await clientConnecte())) {
        // ... on affiche le message
        alert(MESSAGE_CONNEXION);

        // ... et on renvoie vers la connexion
        navigate("/login", {
          // replace : la page de commande ne reste pas dans l'historique
          replace: true,
          // Données passées à la page de connexion :
          state: {
            // revenir ici après la connexion
            retour: "/validation-commande"
          }
        });
      }
    }

    // Lance la vérification
    verifierConnexion();
  // [navigate] : liste des dépendances de l'effet
  }, [navigate]);

  // Enregistrer la commande
  // Fonction appelée par ValidationCommande au clic sur Valider
  async function enregistrerCommande(
    // Articles du panier
    panier,
    // LIVRAISON ou RETRAIT
    modeReception,
    // Adresse saisie
    adresseLivraison,
    // Code promo appliqué (null si aucun)
    codePromo
  ) {
    // Envoie la commande au back-end...
    const response = await fetch(
      // ... route POST /api/commandes
      "http://localhost:8080/api/commandes",
      {
        // Méthode HTTP POST
        method: "POST",
        // Envoie le cookie de session
        credentials: "include",
        // En-têtes HTTP :
        headers: {
          // le corps est du JSON
          "Content-Type": "application/json"
        },
        // Corps de la requête transformé en texte JSON
        body: JSON.stringify({
          // Pour chaque pizza du panier, on garde seulement :
          panier: panier.map((pizza) => ({
            // son identifiant
            id: pizza.id,
            // sa quantité
            quantite: pizza.quantite,
            // sa taille (Moyenne par défaut)
            taille: pizza.taille || "Moyenne",
            // sa pâte (Fine par défaut)
            pate: pizza.pate || "Fine",
            // ses garnitures (aucune par défaut)
            garnitures: pizza.garnitures || []
          })),
          // Mode de réception
          modeReception,
          // Adresse de livraison
          adresseLivraison,
          // Code promo (le serveur recalcule la remise)
          codePromo
        })
      }
    );

    // 401 : session expirée
    if (response.status === 401) {
      // Message...
      alert(
        // ... à l'utilisateur
        "Veuillez vous connecter pour valider votre commande."
      );

      // Retour à la connexion
      navigate("/login", {
        // Données passées :
        state: {
          // revenir ici ensuite
          retour: "/validation-commande"
        }
      });

      // Arrête la fonction
      return;
    }

    // Autre erreur...
    if (!response.ok) {
      // ... on lève une exception (ValidationCommande affiche un message)
      throw new Error("Erreur de validation");
    }

    // Lit la réponse JSON (numéro, total, mode...)
    const resultat = await response.json();

    // Enregistre la confirmation : la page affiche alors le récapitulatif
    setConfirmation(resultat);

    // Vide le panier dans le localStorage
    localStorage.removeItem("panier");
    // Vide le panier dans l'état React
    setPanier([]);
  }

  // Modifier la quantité
  // Change la quantité d'une pizza (+1 ou -1)
  function modifierQuantite(id, variation) {
    // Nouveau tableau construit pizza par pizza
    const nouveauPanier = panier.map((pizza) => {
      // Si c'est la pizza visée (cartId pour les pizzas personnalisées)...
      if ((pizza.cartId || pizza.id) === id) {
        // ... on renvoie une copie modifiée :
        return {
          // toutes ses propriétés...
          ...pizza,
          // ... avec une nouvelle quantité, jamais inférieure à...
          quantite: Math.max(
            // ... 1
            1,
            // ... ancienne quantité + variation
            pizza.quantite + variation
          )
        };
      }

      // Les autres pizzas ne changent pas
      return pizza;
    });

    // Met à jour l'état React
    setPanier(nouveauPanier);

    // Sauvegarde dans le localStorage...
    localStorage.setItem(
      // ... sous la clé panier...
      "panier",
      // ... en texte JSON
      JSON.stringify(nouveauPanier)
    );
  }

  // Supprimer une pizza
  // Supprime une pizza du panier
  function supprimerPizza(id) {
    // Garde toutes les pizzas...
    const nouveauPanier = panier.filter(
      // ... sauf celle qui a cet identifiant
      (pizza) => (pizza.cartId || pizza.id) !== id
    );

    // Met à jour l'état
    setPanier(nouveauPanier);

    // Sauvegarde...
    localStorage.setItem(
      // ... clé panier...
      "panier",
      // ... en JSON
      JSON.stringify(nouveauPanier)
    );
  }

  // Page de confirmation
  // Si la commande vient d'être validée...
  if (confirmation) {
    // ... on affiche la page de confirmation
    return (
      <div className="commande-container">
        {/* Boîte centrale */}
        <div className="commande-box">

          {/* Titre vert de confirmation */}
          <h1 style={{ color: "green" }}>
            ✓ Commande confirmée !
          </h1>

          {/* Remerciement */}
          <h2>Merci pour votre achat.</h2>

          {/* Numéro de la commande */}
          <p>
            Numéro de commande : {confirmation.commandeId}
          </p>

          {/* Mode de réception */}
          <p>
            {/* {" "} ajoute une espace */}
            Mode de réception :{" "}
            {/* Texte selon le mode */}
            {confirmation.modeReception === "LIVRAISON"
              ? "Livraison à domicile"
              : "Retrait sur place"}
          </p>

          {/* Adresse seulement pour une livraison */}
          {confirmation.modeReception === "LIVRAISON" && (
            <p>
              Adresse : {confirmation.adresseLivraison}
            </p>
          )}

          {/* Code promo utilisé et remise, s'il y en a une */}
          {Number(confirmation.remise) > 0 && (
            <p>
              Code promo {confirmation.codePromo} : -{Number(confirmation.remise).toFixed(3)} DT
            </p>
          )}

          {/* Total avec 3 décimales */}
          <div className="commande-total">
            Total :{" "}
            {Number(confirmation.total).toFixed(3)} DT
          </div>

          {/* Message de succès */}
          <p>
            Votre commande a été enregistrée avec succès.
          </p>

          {/* Bouton de retour à l'espace personnel */}
          <button
            type="button"
            className="btn-retour"
            onClick={() =>
              navigate("/espace-personnel", {
                state: { utilisateur },
                replace: true
              })
            }
          >
            Retour à mon espace
          </button>

        </div>
      </div>
    );
  }

  // Sinon, on affiche le formulaire de validation...
  return (
    // ... composant ValidationCommande avec ses props :
    <ValidationCommande
      // le panier
      panier={panier}
      // retour à l'espace personnel
      onRetour={() =>
        navigate("/espace-personnel", {
          state: { utilisateur }
        })
      }
      // fonction d'enregistrement
      onValider={enregistrerCommande}
      // fonction de changement de quantité
      onModifierQuantite={modifierQuantite}
      // fonction de suppression
      onSupprimer={supprimerPizza}
    />
  );
}

// Application principale
// Composant principal exporté
function App() {
  // Renvoie la liste des routes
  return (
    <Routes>

      {/* Adresse / : page d'accueil */}
      <Route path="/" element={<HomePage />} />

      {/* Inscription */}
      <Route path="/signup" element={<Signup />} />

      {/* Connexion client */}
      <Route path="/login" element={<Login />} />

      {/* Espace personnel du client */}
      <Route
        path="/espace-personnel"
        element={<EspacePersonnel />}
      />

      {/* Détail d'une pizza (:id = identifiant dans l'adresse) */}
      <Route
        path="/pizza/:id"
        element={<PizzaDetails />}
      />

      {/* Menu */}
      <Route path="/menu" element={<MenuPage />} />

      {/* Validation de la commande */}
      <Route
        path="/validation-commande"
        element={<CommandePage />}
      />

      {/* Connexion livreur */}
      <Route
        path="/login-livreur"
        element={<LoginLivreur />}
      />

      {/* Espace livreur */}
      <Route
        path="/espace-livreur"
        element={<EspaceLivreur />}
      />

      {/* Missions du livreur */}
      <Route
        path="/missions-livreur"
        element={<MissionsLivreur />}
      />

      {/* Détail d'une mission */}
      <Route
        path="/missions-livreur/:id"
        element={<DetailLivraison />}
      />

      {/* Connexion administrateur */}
      <Route
        path="/login-admin"
        element={<LoginAdmin />}
      />

      {/* Espace administrateur */}
      <Route
        path="/espace-admin"
        element={<EspaceAdmin />}
      />

      {/* Gestion des comptes */}
      <Route
        path="/admin/utilisateurs"
        element={<GestionUtilisateurs />}
      />

      {/* Gestion des commandes */}
      <Route
        path="/admin/commandes"
        element={<GestionCommandes />}
      />

      {/* Statistiques */}
      <Route
        path="/admin/statistiques"
        element={<Statistiques />}
      />

      {/* Gestion des pizzas */}
      <Route
        path="/admin/pizzas"
        element={<GestionPizzas />}
      />

      {/* Tailles et garnitures */}
      <Route
        path="/admin/parametres"
        element={<GestionParametres />}
      />

      {/* Historique des commandes */}
      <Route
        path="/historique-commandes"
        element={<HistoriqueCommandes />}
      />

      {/* Favoris */}
      <Route
        path="/favoris"
        element={<Favoris />}
      />

      {/* Suivi de commande */}
      <Route
        path="/suivi-commande"
        element={<SuiviCommande />}
      />

    </Routes>
  );
}

// Exporte App pour main.jsx
export default App;
