// Fichier : accueil/accueil.jsx
// US01 : contenu de la page d'accueil (présentation et boutons).
// Styles propres à ce composant
import styles from './accueil.module.css';
// Link : lien interne de React Router
import { Link } from "react-router-dom";
// Vidéo de l'équipe (faite avec Gemini), sans le son
import videoPizza from "../../assets/videos/pizza-accueil.mp4";
// Image affichée avant le chargement de la vidéo
import affichePizza from "../../assets/videos/pizza-accueil.jpg";

// Composant de la page d'accueil
function Accueil() {
  // Renvoie le JSX
  return (
    <main className={styles.home} id="accueil">

      {/* Fond : la vidéo de l'équipe en grand, sur tout l'écran (boucle, sans son) */}
      <div className={styles.fond} aria-hidden="true">
        <video
          className={styles.videoFond}
          src={videoPizza}
          poster={affichePizza}
          autoPlay
          muted
          loop
          playsInline
        ></video>
        {/* Voile sombre à gauche pour bien lire le texte */}
        <div className={styles.voile}></div>
        {/* Vapeur chaude qui monte */}
        {Array.from({ length: 5 }, (_, i) => (
          <span key={`v${i}`} className={styles.vapeur} style={{ "--i": i }}></span>
        ))}
        {/* Braises lumineuses */}
        {Array.from({ length: 12 }, (_, i) => (
          <span key={`b${i}`} className={styles.braise} style={{ "--i": i, "--d": (i * 3) % 5 }}></span>
        ))}
      </div>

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
