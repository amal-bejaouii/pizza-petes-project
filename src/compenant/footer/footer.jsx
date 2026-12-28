// Fichier : footer/footer.jsx
// Pied de page : présentation, adresse, contact et réseaux sociaux.

// Bibliothèque React
import React from 'react';
// Styles propres à ce composant
import styles from './footer.module.css';

 
// Image du logo importée (Vite gère le chemin)
import logo from '../../assets/logo.png';

// Composant du pied de page
function Footer() {
  // Renvoie le JSX
  return (
    <footer className={styles.footer}>

      {/* Conteneur des colonnes */}
      <div className={styles.footerContent}>

         
        {/* Colonne 1 : logo et présentation */}
        <div className={styles.footerSection}>

          {/* Logo */}
          <img
            src={logo}
            alt="Pizza Pete's"
            className={styles.logo}
          />

          {/* Texte de présentation */}
          <p>
            Bienvenue chez Pizza Pete's ! Nous vous proposons de délicieuses
            pizzas préparées avec des ingrédients frais et
            beaucoup de passion. Savourez le goût authentique de la pizza
            et venez partager avec nous des moments inoubliables !
          </p>

        </div>

       
        {/* Colonne 2 : adresse */}
        <div className={styles.footerSection}>

          {/* Titre */}
          <h3>Nos Localisations</h3>
            
              <a href="#" target="_blank">📍 Bizerte Centre Ville 7000 </a>
         </div>

         
        {/* Colonne 3 : contact */}
        <div className={styles.footerSection}>

          {/* Titre */}
          <h3>Contact Us</h3>

          {/* Sous-titre */}
          <p>Service Client</p>

          {/* Lien qui lance un appel téléphonique */}
          <a href="tel:+21621345678">
            📞 +216 21 345 678
          </a>

          {/* Lien WhatsApp */}
          <p className={styles.whatsapp}>
            <a href="#" target="_blank" rel="noreferrer">
              💬 Contact us on WhatsApp
            </a>
          </p>

        </div>

        
        {/* Colonne 4 : réseaux sociaux */}
        <div className={styles.footerSection}>

          {/* Titre */}
          <h3>Follow Us</h3>

          {/* Liste des liens */}
          <div className={styles.socialLinks}>

            {/* Facebook */}
            <a href="#" target="_blank" rel="noreferrer">
              Facebook
            </a>

            {/* Instagram */}
            <a href="#" target="_blank" rel="noreferrer">
              Instagram
            </a>

          </div>

        </div>

      </div>
 
      {/* Bas de page */}
      <div className={styles.footerBottom}>
        {/* Copyright */}
        <p>© 2026 Pizza Pete's. All Rights Reserved.</p>
      </div>

    </footer>
  );
}

// Exporte le composant
export default Footer;
