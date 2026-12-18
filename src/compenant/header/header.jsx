
import React from 'react';
import { Link } from 'react-router-dom';
import styles from './header.module.css';

function Header() {
  return (
    <header className={styles.header}>
      <div className={styles.logo}>
        <img
          src="/src/assets/logo.png"
          alt="Logo Pizza Pete's"
        />
        <h2>Pizza Pete's<span>.</span></h2>
      </div>

      <nav className={styles.navbar}>
        <Link to="/">Accueil</Link>
        <Link to="/menu">Menu</Link>
        <Link to="/validation-commande">Commande</Link>
      </nav>
    </header>
  );
}

export default Header;
