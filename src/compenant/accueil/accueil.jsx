// Fichier : accueil/accueil.jsx
// US01 : contenu de la page d'accueil (présentation et boutons).
// Styles propres à ce composant
import styles from './accueil.module.css';
// Link : lien interne de React Router
import { Link } from "react-router-dom";

// Composant de la page d'accueil
function Accueil() {
  // Renvoie le JSX
  return (
    <main className={styles.home} id="accueil">

      {/* Petit titre de bienvenue */}
      <span className={styles.subtitle}>
        BIENVENUE CHEZ PIZZA PETE'S
      </span>

      {/* Titre principal */}
      <h1>
        Trouver la meilleure
        <br />
        <span>Pizza pour vous!</span>
      </h1>

      {/* Sous-titre */}
      <h2>
        Ingrédients Frais, Goût Authentique.
      </h2>

      {/* Texte de présentation */}
      <p>
        Découvrez le délicieux goût de la pizza préparée fraîchement,
        fabriquée avec des ingrédients de qualité et une passion pour la
        cuisine italienne. Chaque tranche vous offre une expérience unique!
      </p>

      {/* Groupe de boutons */}
      <div className={styles.buttons}>
        {/* Bouton vers l'inscription */}
        <Link to="/signup" className={styles.signup}>
          S'inscrire
        </Link>

        {/* Bouton vers la connexion */}
        <Link to="/login" className={styles.login}>
          Se connecter
        </Link>

        {/* Bouton vers le menu */}
        <Link to="/menu" className={styles.menu}>
          Découvrez notre menu
        </Link>

      </div>

    </main>
  );
}

// Exporte le composant
export default Accueil;
