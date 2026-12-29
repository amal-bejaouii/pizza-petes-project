// Fichier : EspacePersonnel/EspacePersonnel.jsx
// US06 : espace personnel du client, avec ses informations et l'accès à toutes ses fonctionnalités.

// Outils de React Router :
import {
  // lire les données passées par la page précédente
  useLocation,
  // changer de page depuis le code
  useNavigate,
  // composant qui redirige directement
  Navigate
} from "react-router-dom";

// En-tête du site
import Header from "../header/header";
// Pied de page
import Footer from "../footer/footer";
// Styles de la page
import "./EspacePersonnel.css";
// Code promo : fenêtre de bienvenue et carte « Mes codes promo »
import { BienvenuePromo, MesCodesPromo } from "../CodesPromo/CodesPromo";

// Composant de l'espace personnel
function EspacePersonnel() {
  // Adresse actuelle et données passées
  const location = useLocation();
  // Fonction pour changer de page
  const navigate = useNavigate();

  // Client transmis par la page de connexion
  const utilisateur = location.state?.utilisateur;

  // Vérifier les informations du client
  // Pas de client : on n'a rien à afficher...
  if (!utilisateur) {
    // ... redirection immédiate vers la connexion
    return <Navigate to="/login" replace />;
  }

  // Déconnexion du client
  // Déconnexion
  async function deconnexion() {
    // try : gestion des erreurs
    try {
      // Appelle...
      const response = await fetch(
        // ... POST /api/logout...
        "http://localhost:8080/api/logout",
        {
          // ... en POST...
          method: "POST",
          // ... avec le cookie de session
          credentials: "include"
        }
      );

      // Réponse en erreur...
      if (!response.ok) {
        // ... on passe dans le catch
        throw new Error();
      }

      // Retour à la page de connexion...
      navigate("/login", {
        // ... sans pouvoir revenir en arrière
        replace: true
      });

    // En cas d'erreur...
    } catch {
      // ... message
      alert("Impossible de se déconnecter.");
    }
  }

  // Fonctionnalités du client
  // Liste des cartes affichées (une par fonctionnalité)
  const fonctionnalites = [
    {
      // Carte du menu
      titre: "Notre menu",
      // Texte de la carte
      description: "Découvrez toutes nos délicieuses pizzas.",
      // Icône
      icon: "🍕",
      // Texte du bouton
      bouton: "Découvrir le menu",
      // Action du bouton :
      action: () =>
        // ouvrir le menu en passant le client
        navigate("/menu", {
          state: { utilisateur }
        })
    },
    {
      // Carte du panier
      titre: "Mon panier",
      description: "Consultez et gérez vos pizzas sélectionnées.",
      icon: "🛒",
      bouton: "Voir mon panier",
      // Action du bouton :
      action: () =>
        // ouvrir la page de commande
        navigate("/validation-commande", {
          state: { utilisateur }
        })
    },
    {
      // Carte de l'historique (US14)
      titre: "Mes commandes",
      description: "Consultez l'historique de vos commandes.",
      icon: "📋",
      bouton: "Voir mes commandes",
      // Action du bouton :
      action: () =>
        // ouvrir l'historique
        navigate("/historique-commandes", {
          state: { utilisateur }
        })
    },
    {
      // Carte du suivi (US17)
      titre: "Suivi de commande",
      description: "Suivez l'avancement de vos commandes.",
      icon: "🚚",
      bouton: "Suivre ma commande",
      // Action du bouton :
      action: () =>
        // ouvrir le suivi
        navigate("/suivi-commande", {
          state: { utilisateur }
        })
    },
    {
      // Carte des favoris (US15)
      titre: "Mes favoris",
      description: "Retrouvez facilement vos pizzas préférées.",
      icon: "❤️",
      bouton: "Voir mes favoris",
      // Action du bouton :
      action: () =>
        // ouvrir les favoris
        navigate("/favoris", {
          state: { utilisateur }
        })
    }
  ];

  // Renvoie le JSX
  return (
    <div className="dashboard-client">

      {/* En-tête */}
      <Header />

      {/* Contenu principal */}
      <main className="dashboard-main">

        {/* BIENVENUE ET PROFIL CLIENT */}
        {/* Bannière de bienvenue */}
        <section className="dashboard-hero">

          {/* Contenu de la bannière */}
          <div className="dashboard-hero-content">

            {/* Petit titre */}
            <span className="dashboard-label">
              BIENVENUE CHEZ PIZZA PETE'S
            </span>

            {/* Haut de la bannière */}
            <div className="dashboard-hero-top">

              {/* Salutation */}
              <div className="dashboard-greeting">

                {/* Bonjour avec le prénom du client */}
                <h1>
                  Bonjour {utilisateur.prenom} !
                </h1>

                {/* Texte d'accueil */}
                <p>
                  Heureux de vous retrouver.
                  Découvrez nos pizzas et profitez de votre espace personnel.
                </p>

              </div>

              {/* INFORMATIONS DU CLIENT */}
              {/* Bloc des informations du client */}
              <div className="dashboard-user-info">

                {/* Icône */}
                <span className="user-icon">
                  👤
                </span>

                {/* Nom et téléphone */}
                <div>

                  {/* Prénom et nom */}
                  <strong>
                    {utilisateur.prenom} {utilisateur.nom}
                  </strong>

                  {/* Téléphone */}
                  <small>
                    {utilisateur.telephone}
                  </small>

                </div>

              </div>

            </div>

          </div>

        </section>

        {/* LES FONCTIONNALITÉS */}
        {/* Section des cartes */}
        {/* Codes promo du client */}
        <MesCodesPromo />

        <section className="dashboard-features">

          {/* Grille des cartes */}
          <div className="dashboard-grid">

            {/* Une carte par élément de la liste fonctionnalites */}
            {fonctionnalites.map((item, index) => (

              <article
                className="dashboard-card"
                key={index}
              >

                {/* Icône de la carte */}
                <div className="dashboard-card-icon">
                  {item.icon}
                </div>

                {/* Titre */}
                <h3>{item.titre}</h3>

                {/* Description */}
                <p>{item.description}</p>

                {/* Bouton qui exécute l'action de la carte */}
                <button onClick={item.action}>
                  {item.bouton} →
                </button>

              </article>

            ))}

          </div>

        </section>

        {/* Message de bienvenue avec le code offert, juste après l'inscription */}
        {location.state?.nouveauClient && (
          <BienvenuePromo
            prenom={utilisateur.prenom}
            // Fermeture : on enlève « nouveauClient » pour ne pas la revoir
            onFermer={() =>
              navigate("/espace-personnel", { replace: true, state: { utilisateur } })
            }
          />
        )}

        {/* DÉCONNEXION */}
        {/* Section de déconnexion */}
        <section className="dashboard-logout">

          {/* Bouton de déconnexion */}
          <button onClick={deconnexion}>
            Se déconnecter
          </button>

        </section>

      </main>

      {/* Pied de page */}
      <Footer />

    </div>
  );
}

// Exporte le composant
export default EspacePersonnel;
