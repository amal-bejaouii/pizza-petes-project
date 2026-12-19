
import {
  useLocation,
  useNavigate,
  Navigate
} from "react-router-dom";

import Header from "../header/header";
import Footer from "../footer/footer";
import "./EspacePersonnel.css";

function EspacePersonnel() {
  const location = useLocation();
  const navigate = useNavigate();

  const utilisateur = location.state?.utilisateur;

  // Vérifier les informations du client
  if (!utilisateur) {
    return <Navigate to="/login" replace />;
  }

  // Déconnexion du client
  async function deconnexion() {
    try {
      const response = await fetch(
        "http://localhost:8080/api/logout",
        {
          method: "POST",
          credentials: "include"
        }
      );

      if (!response.ok) {
        throw new Error();
      }

      navigate("/login", {
        replace: true
      });

    } catch {
      alert("Impossible de se déconnecter.");
    }
  }

  // Fonctionnalités du client
  const fonctionnalites = [
    {
      titre: "Notre menu",
      description: "Découvrez toutes nos délicieuses pizzas.",
      icon: "🍕",
      bouton: "Découvrir le menu",
      action: () =>
        navigate("/menu", {
          state: { utilisateur }
        })
    },
    {
      titre: "Mon panier",
      description: "Consultez et gérez vos pizzas sélectionnées.",
      icon: "🛒",
      bouton: "Voir mon panier",
      action: () =>
        navigate("/validation-commande", {
          state: { utilisateur }
        })
    },
    {
      titre: "Mes commandes",
      description: "Consultez l'historique de vos commandes.",
      icon: "📋",
      bouton: "Voir mes commandes",
      action: () =>
        navigate("/historique-commandes", {
          state: { utilisateur }
        })
    },
    {
      titre: "Suivi de commande",
      description: "Suivez l'avancement de vos commandes.",
      icon: "🚚",
      bouton: "Suivre ma commande",
      action: () =>
        navigate("/suivi-commande", {
          state: { utilisateur }
        })
    },
    {
      titre: "Mes favoris",
      description: "Retrouvez facilement vos pizzas préférées.",
      icon: "❤️",
      bouton: "Voir mes favoris",
      action: () =>
        navigate("/favoris", {
          state: { utilisateur }
        })
    }
  ];

  return (
    <div className="dashboard-client">

      <Header />

      <main className="dashboard-main">

        {/* BIENVENUE ET PROFIL CLIENT */}
        <section className="dashboard-hero">

          <div className="dashboard-hero-content">

            <span className="dashboard-label">
              BIENVENUE CHEZ PIZZA PETE'S
            </span>

            <div className="dashboard-hero-top">

              <div className="dashboard-greeting">

                <h1>
                  Bonjour {utilisateur.prenom} !
                </h1>

                <p>
                  Heureux de vous retrouver.
                  Découvrez nos pizzas et profitez de votre espace personnel.
                </p>

              </div>

              {/* INFORMATIONS DU CLIENT */}
              <div className="dashboard-user-info">

                <span className="user-icon">
                  👤
                </span>

                <div>

                  <strong>
                    {utilisateur.prenom} {utilisateur.nom}
                  </strong>

                  <small>
                    {utilisateur.telephone}
                  </small>

                </div>

              </div>

            </div>

          </div>

        </section>

        {/* LES FONCTIONNALITÉS */}
        <section className="dashboard-features">

          <div className="dashboard-grid">

            {fonctionnalites.map((item, index) => (

              <article
                className="dashboard-card"
                key={index}
              >

                <div className="dashboard-card-icon">
                  {item.icon}
                </div>

                <h3>{item.titre}</h3>

                <p>{item.description}</p>

                <button onClick={item.action}>
                  {item.bouton} →
                </button>

              </article>

            ))}

          </div>

        </section>

        {/* DÉCONNEXION */}
        <section className="dashboard-logout">

          <button onClick={deconnexion}>
            Se déconnecter
          </button>

        </section>

      </main>

      <Footer />

    </div>
  );
}

export default EspacePersonnel;
