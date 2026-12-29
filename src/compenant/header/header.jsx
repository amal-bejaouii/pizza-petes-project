// Fichier : header/header.jsx
// En-tête du site : logo et liens de navigation.

// Bibliothèque React
import React from 'react';
// Link : lien interne qui change de page sans recharger
import { Link } from 'react-router-dom';
// Styles propres à ce composant (CSS module)
import styles from './header.module.css';

// Composant de l'en-tête
function Header() {
  // Renvoie le JSX
  return (
    <header className={styles.header}>
      {/* Zone du logo */}
      <div className={styles.logo}>
        {/* Image du logo */}
        <img
          src="/src/assets/logo.png"
          alt="Logo Pizza Pete's"
        />
        {/* Nom du site */}
        <h2>Pizza Pete's<span>.</span></h2>
      </div>

      {/* Barre de navigation */}
      <nav className={styles.navbar}>
        {/* Lien vers l'accueil */}
        <Link to="/">Accueil</Link>
        {/* Lien vers le menu */}
        <Link to="/menu">Menu</Link>
        {/* Lien vers la page de commande */}
        <Link to="/validation-commande">Commande</Link>
      </nav>
    </header>
  );
}

// Exporte le composant
export default Header;
