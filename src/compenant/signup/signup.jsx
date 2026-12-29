// Fichier : signup/signup.jsx
// US04 : formulaire d'inscription d'un nouveau client.

// Hook d'état
import { useState } from "react";
// Lien interne et navigation
import { Link, useNavigate } from "react-router-dom";
// Styles de la page
import styles from "./signup.module.css";

// Composant de la page d'inscription
function Signup() {
  // Fonction pour changer de page
  const navigate = useNavigate();

  // Stocker les valeurs saisies dans le formulaire
  // État : un seul objet pour tous les champs du formulaire
  const [formData, setFormData] = useState({
    // nom
    nom: "",
    // prénom
    prenom: "",
    // nom d'utilisateur
    username: "",
    // téléphone
    telephone: "",
    // mot de passe
    password: "",
    // confirmation du mot de passe
    confirmPassword: ""
  });

  // Gérer les modifications des champs
  // Appelée à chaque frappe dans un champ
  function handleChange(e) {
    // Nom du champ et valeur saisie
    const { name, value } = e.target;

    // Met à jour l'objet...
    setFormData({
      // ... en gardant les autres champs...
      ...formData,
      // ... et en changeant celui-ci ([name] = clé dynamique)
      [name]: value
    });
  }

  // Vérifier et envoyer les données au backend
  // Appelée à l'envoi du formulaire
  async function handleSubmit(e) {
    // Empêche le rechargement de la page
    e.preventDefault();

    // 1. Vérifier le numéro de téléphone : exactement 8 chiffres
    // Expression régulière : exactement 8 chiffres
    const telephoneRegex = /^[0-9]{8}$/;

    // Téléphone non conforme...
    if (!telephoneRegex.test(formData.telephone)) {
      // ... message...
      alert("Le numéro de téléphone doit contenir exactement 8 chiffres !");
      // ... arrêt
      return;
    }

    // 2. Vérifier la longueur du mot de passe
    // Moins de 8 caractères...
    if (formData.password.length < 8) {
      // ... message...
      alert("Le mot de passe doit contenir au moins 8 caractères !");
      // ... arrêt
      return;
    }

    // 3. Vérifier la présence d'une lettre majuscule
    // Aucune majuscule...
    if (!/[A-Z]/.test(formData.password)) {
      // ... message...
      alert("Le mot de passe doit contenir au moins une lettre majuscule !");
      // ... arrêt
      return;
    }

    // 4. Vérifier la présence d'un chiffre
    // Aucun chiffre...
    if (!/[0-9]/.test(formData.password)) {
      // ... message...
      alert("Le mot de passe doit contenir au moins un chiffre !");
      // ... arrêt
      return;
    }

    // 5. Vérifier que les deux mots de passe sont identiques
    // Confirmation différente...
    if (formData.password !== formData.confirmPassword) {
      // ... message...
      alert("Les mots de passe ne correspondent pas !");
      // ... arrêt
      return;
    }

    // try : gestion des erreurs réseau
    try {
      // 6. Envoyer les informations au backend Spring Boot
      // Appelle POST /api/signup
      const response = await fetch("http://localhost:8080/api/signup", {
        // Méthode POST
        method: "POST",
        // En-têtes :
        headers: {
          // le corps est du JSON
          "Content-Type": "application/json"
        },
        // Corps JSON :
        body: JSON.stringify({
          // nom
          nom: formData.nom,
          // prénom
          prenom: formData.prenom,
          // nom d'utilisateur
          username: formData.username,
          // téléphone
          telephone: formData.telephone,
          // mot de passe (crypté côté serveur)
          password: formData.password
        })
      });

      // Récupérer la réponse du backend
      // Lit la réponse JSON
      const result = await response.json();

      // Vérifier si l'inscription a réussi
      // Erreur (400 champs, 409 doublon...)...
      if (!response.ok) {
        // ... message du serveur...
        alert(result.message || "Une erreur est survenue lors de l'inscription.");
        // ... arrêt
        return;
      }

      // Message de succès
      alert("Votre compte a été créé avec succès !");

      // Réinitialiser le formulaire
      // Vide le formulaire
      setFormData({
        nom: "",
        prenom: "",
        username: "",
        telephone: "",
        password: "",
        confirmPassword: "",
      });

      // Va à l'espace personnel...
      // Rediriger vers la page personnelle
      // ... avec les données passées :
      navigate("/espace-personnel", {
        state: {
          // l'utilisateur créé
          utilisateur: {
            nom: formData.nom,
            prenom: formData.prenom,
            username: formData.username,
            telephone: formData.telephone
          },
          // nouveau client : l'espace personnel affiche le message de bienvenue avec le code promo
          nouveauClient: true
        },
        // remplace la page d'inscription dans l'historique
        replace: true
      });

    // Serveur injoignable...
    } catch (error) {
      // Gérer les problèmes de connexion avec le backend
      // ... erreur dans la console
      console.error("Erreur :", error);
      // ... message
      alert("Impossible de contacter le serveur. Vérifiez que Spring Boot est démarré.");
    }
  }

  // Renvoie le JSX
  return (
    <div className={styles.signupPage}>
      {/* Boîte du formulaire */}
      <div className={styles.signupBox}>

        {/* Titre */}
        <h1>Créer un compte</h1>

        {/* Sous-titre */}
        <p className={styles.subtitle}>
          Rejoignez Pizza Pete's !
        </p>

        {/* Formulaire ; handleSubmit est appelée à l'envoi */}
        <form onSubmit={handleSubmit}>

          {/* Champ nom */}
          <div className={styles.inputGroup}>
            <label>Nom</label>
            <input
              type="text"
              name="nom"
              placeholder="Votre nom"
              value={formData.nom}
              onChange={handleChange}
              required
            />
          </div>

          {/* Champ prénom */}
          <div className={styles.inputGroup}>
            <label>Prénom</label>
            <input
              type="text"
              name="prenom"
              placeholder="Votre prénom"
              value={formData.prenom}
              onChange={handleChange}
              required
            />
          </div>

          {/* Champ username */}
          <div className={styles.inputGroup}>
            <label>Username</label>
            <input
              type="text"
              name="username"
              placeholder="Choisissez un username"
              value={formData.username}
              onChange={handleChange}
              required
            />
          </div>

          {/* Champ téléphone */}
          <div className={styles.inputGroup}>
            <label>Numéro de téléphone</label>
            <input
              type="tel"
              name="telephone"
              placeholder="Votre numéro de téléphone"
              value={formData.telephone}
              onChange={handleChange}
              required
            />
          </div>

          {/* Champ mot de passe (8 caractères minimum) */}
          <div className={styles.inputGroup}>
            <label>Mot de passe</label>
            <input
              type="password"
              name="password"
              placeholder="Créer un mot de passe"
              value={formData.password}
              onChange={handleChange}
              minLength="8"
              required
            />
          </div>

          {/* Champ de confirmation */}
          <div className={styles.inputGroup}>
            <label>Confirmer le mot de passe</label>
            <input
              type="password"
              name="confirmPassword"
              placeholder="Confirmer votre mot de passe"
              value={formData.confirmPassword}
              onChange={handleChange}
              required
            />
          </div>

          {/* Bouton d'envoi */}
          <button type="submit" className={styles.createBtn}>
            Créer mon compte
          </button>

        </form>

        {/* Lien vers la connexion pour ceux qui ont déjà un compte */}
        <p className={styles.loginText}>
          Vous avez déjà un compte ?
          {" "}
          <Link to="/login">Se connecter</Link>
        </p>

      </div>
    </div>
  );
}

// Exporte le composant
export default Signup;
