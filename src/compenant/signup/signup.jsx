
import { useState } from "react";
import { Link, useNavigate } from "react-router-dom";
import styles from "./signup.module.css";

function Signup() {
  const navigate = useNavigate();

  // Stocker les valeurs saisies dans le formulaire
  const [formData, setFormData] = useState({
    nom: "",
    prenom: "",
    username: "",
    telephone: "",
    password: "",
    confirmPassword: ""
  });

  // Gérer les modifications des champs
  function handleChange(e) {
    const { name, value } = e.target;

    setFormData({
      ...formData,
      [name]: value
    });
  }

  // Vérifier et envoyer les données au backend
  async function handleSubmit(e) {
    e.preventDefault();

    // 1. Vérifier le numéro de téléphone : exactement 8 chiffres
    const telephoneRegex = /^[0-9]{8}$/;

    if (!telephoneRegex.test(formData.telephone)) {
      alert("Le numéro de téléphone doit contenir exactement 8 chiffres !");
      return;
    }

    // 2. Vérifier la longueur du mot de passe
    if (formData.password.length < 8) {
      alert("Le mot de passe doit contenir au moins 8 caractères !");
      return;
    }

    // 3. Vérifier la présence d'une lettre majuscule
    if (!/[A-Z]/.test(formData.password)) {
      alert("Le mot de passe doit contenir au moins une lettre majuscule !");
      return;
    }

    // 4. Vérifier la présence d'un chiffre
    if (!/[0-9]/.test(formData.password)) {
      alert("Le mot de passe doit contenir au moins un chiffre !");
      return;
    }

    // 5. Vérifier que les deux mots de passe sont identiques
    if (formData.password !== formData.confirmPassword) {
      alert("Les mots de passe ne correspondent pas !");
      return;
    }

    try {
      // 6. Envoyer les informations au backend Spring Boot
      const response = await fetch("http://localhost:8080/api/signup", {
        method: "POST",
        headers: {
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          nom: formData.nom,
          prenom: formData.prenom,
          username: formData.username,
          telephone: formData.telephone,
          password: formData.password
        })
      });

      // Récupérer la réponse du backend
      const result = await response.json();

      // Vérifier si l'inscription a réussi
      if (!response.ok) {
        alert(result.message || "Une erreur est survenue lors de l'inscription.");
        return;
      }

      alert("Votre compte a été créé avec succès !");

      // Réinitialiser le formulaire
      setFormData({
        nom: "",
        prenom: "",
        username: "",
        telephone: "",
        password: "",
        confirmPassword: "",
      });

      // Rediriger vers la page personnelle
      navigate("/espace-personnel", {
        state: {
          utilisateur: {
            nom: formData.nom,
            prenom: formData.prenom,
            username: formData.username,
            telephone: formData.telephone
          }
        },
        replace: true
      });

    } catch (error) {
      // Gérer les problèmes de connexion avec le backend
      console.error("Erreur :", error);
      alert("Impossible de contacter le serveur. Vérifiez que Spring Boot est démarré.");
    }
  }

  return (
    <div className={styles.signupPage}>
      <div className={styles.signupBox}>

        <h1>Créer un compte</h1>

        <p className={styles.subtitle}>
          Rejoignez Pizza Pete's !
        </p>

        <form onSubmit={handleSubmit}>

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

          <button type="submit" className={styles.createBtn}>
            Créer mon compte
          </button>

        </form>

        <p className={styles.loginText}>
          Vous avez déjà un compte ?
          {" "}
          <Link to="/login">Se connecter</Link>
        </p>

      </div>
    </div>
  );
}

export default Signup;
