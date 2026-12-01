
import { useState } from "react";
import { useLocation, useNavigate, Navigate } from "react-router-dom";
import "./EspacePersonnel.css";

function EspacePersonnel() {
  const location = useLocation();
  const navigate = useNavigate();

  // Recuperer les informations de l'utilisateur connecte
  const utilisateur = location.state?.utilisateur;

  // Garder les informations actuelles de l'utilisateur
const [utilisateurActuel, setUtilisateurActuel] = useState(utilisateur);

  // Gerer le mode affichage ou modification
  const [modifier, setModifier] = useState(false);

  // Stocker les informations personnelles
  const [formData, setFormData] = useState({
    nom: utilisateur?.nom || "",
    prenom: utilisateur?.prenom || "",
    username: utilisateur?.username || "",
    telephone: utilisateur?.telephone || ""
  });

  // Si aucun utilisateur n'est transmis, retourner vers Login
  if (!utilisateur) {
    return <Navigate to="/login" replace />;
  }

  // Gerer les changements dans les champs
  function handleChange(e) {
    const { name, value } = e.target;

    setFormData({
      ...formData,
      [name]: value
    });
  }

  // Enregistrer les modifications dans l'affichage
  // La connexion avec Spring Boot sera ajoutee dans l'etape suivante
  
  // Envoyer les modifications au backend Spring Boot
  async function handleSubmit(e) {
    e.preventDefault();

    try {
      // Envoyer les nouvelles informations au serveur
      const response = await fetch(
        `http://localhost:8080/api/profile/${utilisateur.id}`,
        {
          method: "PUT",
          headers: {
            "Content-Type": "application/json"
          },
          body: JSON.stringify(formData)
        }
      );

      // Recuperer la reponse du backend
      const result = await response.json();

      // Verifier si la modification a reussi
      if (!response.ok) {
        alert(result.message || "Erreur lors de la modification du profil.");
        return;
      }

      // Mettre a jour les informations affichees
      setUtilisateurActuel(result);
      setFormData({
        nom: result.nom,
        prenom: result.prenom,
        username: result.username,
        telephone: result.telephone
      });

      setModifier(false);

      alert("Votre profil a ete modifie avec succes !");

    } catch (error) {
      console.error("Erreur :", error);
      alert("Impossible de contacter le serveur Spring Boot.");
    }
  }


  // Fonction pour annuler les modifications
  function annulerModification() {
     setFormData({
      nom: utilisateurActuel.nom || "",
      prenom: utilisateurActuel.prenom || "",
      username: utilisateurActuel.username || "",
      telephone: utilisateurActuel.telephone || ""
   });

  setModifier(false);
}

  // Fonction de deconnexion
  function deconnexion() {
    navigate("/login", { replace: true });
  }

  return (
    <div className="espace-container">
      <div className="espace-box">

        <h1>Mon espace personnel</h1>

        <h2>
          Bienvenue {utilisateurActuel.prenom} {utilisateurActuel.nom} !
        </h2>

          // Formulaire de modification du profil
          <form onSubmit={handleSubmit}>

            <div className="espace-infos">

              <label>Nom</label>
              <input
                type="text"
                name="nom"
                value={formData.nom}
                onChange={handleChange}
                required
              />

              <label>Prénom</label>
              <input
                type="text"
                name="prenom"
                value={formData.prenom}
                onChange={handleChange}
                required
              />

              <label>Username</label>
              <input
                type="text"
                name="username"
                value={formData.username}
                onChange={handleChange}
                required
              />

              <label>Téléphone</label>
              <input
                type="tel"
                name="telephone"
                value={formData.telephone}
                onChange={handleChange}
                pattern="[0-9]{8}"
                title="Le numéro doit contenir exactement 8 chiffres"
                required
              />

            </div>

            <button type="submit">
              Enregistrer les modifications
            </button>

            <button
              type="button"
              className="btn-annuler"
              onClick={annulerModification}
            >
              Annuler
            </button>

          </form>

          // Affichage des informations personnelles
          <>
            <div className="espace-infos">

              <p><strong>Nom :</strong> {formData.nom}</p>

              <p><strong>Prénom :</strong> {formData.prenom}</p>

              <p><strong>Username :</strong> {formData.username}</p>

              <p><strong>Téléphone :</strong> {formData.telephone}</p>

            </div>

            <button onClick={() => setModifier(true)}>
              Modifier mon profil
            </button>
          </>

        <button onClick={() => navigate("/")}>
          Retour à l'accueil
        </button>

        <button onClick={deconnexion}>
          Se déconnecter
        </button>

      </div>
    </div>
  );
}

export default EspacePersonnel;
