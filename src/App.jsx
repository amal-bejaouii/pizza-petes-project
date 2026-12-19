
import "./App.css";
import { useEffect, useState } from "react";

import {
  clientConnecte,
  MESSAGE_CONNEXION
} from "./utils/session";

import HistoriqueCommandes from "./compenant/HistoriqueCommandes/HistoriqueCommandes";
import Favoris from "./compenant/favoris/favoris";
import SuiviCommande from "./compenant/SuiviCommande/SuiviCommande";
import Header from "./compenant/header/header";
import Accueil from "./compenant/accueil/accueil";
import Footer from "./compenant/footer/footer";
import PizzaDetails from "./compenant/PizzaDetails/PizzaDetails";
import Signup from "./compenant/signup/signup";
import Login from "./compenant/Login/Login";
import PizzaList from "./compenant/PizzaList";
import EspacePersonnel from "./compenant/EspacePersonnel/EspacePersonnel";
import ValidationCommande from "./compenant/ValidationCommande/ValidationCommande";

import LoginLivreur from "./compenant/livreur/LoginLivreur";
import EspaceLivreur from "./compenant/livreur/espacelivreur";
import MissionsLivreur from "./compenant/livreur/MissionsLivreur";
import DetailLivraison from "./compenant/livreur/DetailLivraison";

import LoginAdmin from "./compenant/Admin/LoginAdmin";
import EspaceAdmin from "./compenant/Admin/EspaceAdmin";
import GestionPizzas from "./compenant/Admin/GestionPizzas";
import GestionParametres from "./compenant/Admin/GestionParametres";
import GestionUtilisateurs from "./compenant/Admin/GestionUtilisateurs";
import GestionCommandes from "./compenant/Admin/GestionCommandes";
import Statistiques from "./compenant/Admin/Statistiques";

import {
  Routes,
  Route,
  useNavigate,
  useLocation
} from "react-router-dom";

// Page d'accueil
function HomePage() {
  return (
    <div className="app">
      <section className="hero">
        <div className="hero-overlay"></div>
        <Header />
        <Accueil />
      </section>
      <Footer />
    </div>
  );
}

// Page menu
function MenuPage() {
  return (
    <div className="app">
      <Header />
      <PizzaList />
      <Footer />
    </div>
  );
}

// Page commande
function CommandePage() {
  const navigate = useNavigate();
  const location = useLocation();

  // Récupérer les informations du client
  const utilisateur = location.state?.utilisateur;

  const [panier, setPanier] = useState(() => {
    try {
      return JSON.parse(
        localStorage.getItem("panier") || "[]"
      );
    } catch {
      return [];
    }
  });

  const [confirmation, setConfirmation] = useState(null);

  // Vérifier la connexion
  useEffect(() => {
    async function verifierConnexion() {
      if (!(await clientConnecte())) {
        alert(MESSAGE_CONNEXION);

        navigate("/login", {
          replace: true,
          state: {
            retour: "/validation-commande"
          }
        });
      }
    }

    verifierConnexion();
  }, [navigate]);

  // Enregistrer la commande
  async function enregistrerCommande(
    panier,
    modeReception,
    adresseLivraison
  ) {
    const response = await fetch(
      "http://localhost:8080/api/commandes",
      {
        method: "POST",
        credentials: "include",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          panier: panier.map((pizza) => ({
            id: pizza.id,
            quantite: pizza.quantite,
            taille: pizza.taille || "Moyenne",
            pate: pizza.pate || "Fine",
            garnitures: pizza.garnitures || []
          })),
          modeReception,
          adresseLivraison
        })
      }
    );

    if (response.status === 401) {
      alert(
        "Veuillez vous connecter pour valider votre commande."
      );

      navigate("/login", {
        state: {
          retour: "/validation-commande"
        }
      });

      return;
    }

    if (!response.ok) {
      throw new Error("Erreur de validation");
    }

    const resultat = await response.json();

    setConfirmation(resultat);

    localStorage.removeItem("panier");
    setPanier([]);
  }

  // Modifier la quantité
  function modifierQuantite(id, variation) {
    const nouveauPanier = panier.map((pizza) => {
      if ((pizza.cartId || pizza.id) === id) {
        return {
          ...pizza,
          quantite: Math.max(
            1,
            pizza.quantite + variation
          )
        };
      }

      return pizza;
    });

    setPanier(nouveauPanier);

    localStorage.setItem(
      "panier",
      JSON.stringify(nouveauPanier)
    );
  }

  // Supprimer une pizza
  function supprimerPizza(id) {
    const nouveauPanier = panier.filter(
      (pizza) => (pizza.cartId || pizza.id) !== id
    );

    setPanier(nouveauPanier);

    localStorage.setItem(
      "panier",
      JSON.stringify(nouveauPanier)
    );
  }

  // Page de confirmation
  if (confirmation) {
    return (
      <div className="commande-container">
        <div className="commande-box">

          <h1 style={{ color: "green" }}>
            ✓ Commande confirmée !
          </h1>

          <h2>Merci pour votre achat.</h2>

          <p>
            Numéro de commande : {confirmation.commandeId}
          </p>

          <p>
            Mode de réception :{" "}
            {confirmation.modeReception === "LIVRAISON"
              ? "Livraison à domicile"
              : "Retrait sur place"}
          </p>

          {confirmation.modeReception === "LIVRAISON" && (
            <p>
              Adresse : {confirmation.adresseLivraison}
            </p>
          )}

          <div className="commande-total">
            Total :{" "}
            {Number(confirmation.total).toFixed(3)} DT
          </div>

          <p>
            Votre commande a été enregistrée avec succès.
          </p>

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

  return (
    <ValidationCommande
      panier={panier}
      onRetour={() =>
        navigate("/espace-personnel", {
          state: { utilisateur }
        })
      }
      onValider={enregistrerCommande}
      onModifierQuantite={modifierQuantite}
      onSupprimer={supprimerPizza}
    />
  );
}

// Application principale
function App() {
  return (
    <Routes>

      <Route path="/" element={<HomePage />} />

      <Route path="/signup" element={<Signup />} />

      <Route path="/login" element={<Login />} />

      <Route
        path="/espace-personnel"
        element={<EspacePersonnel />}
      />

      <Route
        path="/pizza/:id"
        element={<PizzaDetails />}
      />

      <Route path="/menu" element={<MenuPage />} />

      <Route
        path="/validation-commande"
        element={<CommandePage />}
      />

      <Route
        path="/login-livreur"
        element={<LoginLivreur />}
      />

      <Route
        path="/espace-livreur"
        element={<EspaceLivreur />}
      />

      <Route
        path="/missions-livreur"
        element={<MissionsLivreur />}
      />

      <Route
        path="/missions-livreur/:id"
        element={<DetailLivraison />}
      />

      <Route
        path="/login-admin"
        element={<LoginAdmin />}
      />

      <Route
        path="/espace-admin"
        element={<EspaceAdmin />}
      />

      <Route
        path="/admin/utilisateurs"
        element={<GestionUtilisateurs />}
      />

      <Route
        path="/admin/commandes"
        element={<GestionCommandes />}
      />

      <Route
        path="/admin/statistiques"
        element={<Statistiques />}
      />

      <Route
        path="/admin/pizzas"
        element={<GestionPizzas />}
      />

      <Route
        path="/admin/parametres"
        element={<GestionParametres />}
      />

      <Route
        path="/historique-commandes"
        element={<HistoriqueCommandes />}
      />

      <Route
        path="/favoris"
        element={<Favoris />}
      />

      <Route
        path="/suivi-commande"
        element={<SuiviCommande />}
      />

    </Routes>
  );
}

export default App;
