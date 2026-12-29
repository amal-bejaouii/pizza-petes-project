// Fichier : ValidationCommande/ValidationCommande.jsx
// US11, US12, US13 : récapitulatif du panier, quantités, suppression ; US09 : livraison ou retrait.

// Hook d'état
import { useState } from "react";
// Styles de la page
import "./ValidationCommande.css";

// Composant ; reçoit ses données et fonctions depuis App.jsx (props) :
function ValidationCommande({
  // le panier (tableau vide par défaut)
  panier = [],
  // fonction de retour à l'espace personnel
  onRetour,
  // fonction qui enregistre la commande
  onValider,
  // fonction qui change une quantité
  onModifierQuantite,
  // fonction qui supprime une pizza
  onSupprimer
}) {
  // État : message d'erreur affiché
  const [erreur, setErreur] = useState("");
  // État : vrai pendant l'envoi de la commande
  const [chargement, setChargement] = useState(false);

  // Mode de réception et adresse de livraison
  // État : mode choisi (vide au départ)
  const [modeReception, setModeReception] = useState("");
  // État : rue saisie
  const [rue, setRue] = useState("");
  // État : ville saisie
  const [ville, setVille] = useState("");

  // Code promo
  // État : texte tapé dans le champ du code promo
  const [codeSaisi, setCodeSaisi] = useState("");
  // État : code promo accepté par le serveur (null si aucun)
  const [promo, setPromo] = useState(null);
  // État : message d'erreur du code promo
  const [erreurPromo, setErreurPromo] = useState("");
  // État : vrai pendant la vérification du code
  const [verification, setVerification] = useState(false);

  // Adresse complète :
  const adresseLivraison =
    // seulement pour une livraison...
    modeReception === "LIVRAISON"
      // ... rue et ville, sans les vides, séparées par une virgule
      ? [rue.trim(), ville.trim()].filter(Boolean).join(", ")
      // ... sinon texte vide
      : "";

  // Calcul du montant total
  // Total du panier :
  const total = panier.reduce(
    // pour chaque pizza...
    (somme, pizza) =>
      // ... on ajoute prix x quantité
      somme + Number(pizza.prix) * pizza.quantite,
    // La somme commence à 0
    0
  );

  // Code promo appliqué seulement si le panier atteint encore le minimum du code
  const promoValide = promo && total >= Number(promo.minimum);
  // Remise en DT : total × pourcentage ÷ 100, arrondie au millime (le serveur refait le calcul)
  const remise = promoValide
    ? Math.round(total * promo.pourcentage * 10) / 1000
    : 0;
  // Total à payer après la remise
  const totalFinal = total - remise;

  // Vérifie le code promo auprès du serveur (POST /api/promo/verifier)
  async function appliquerCode() {
    // Efface l'ancien message
    setErreurPromo("");
    // Code tapé, sans espaces autour
    const code = codeSaisi.trim();
    // Champ vide : message et arrêt
    if (!code) {
      setErreurPromo("Saisissez un code promo.");
      return;
    }
    // try : gestion des erreurs réseau
    try {
      // Vérification en cours (bouton désactivé)
      setVerification(true);
      // Appelle le serveur avec le code et le sous-total
      const response = await fetch("http://localhost:8080/api/promo/verifier", {
        method: "POST",
        credentials: "include",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ code, sousTotal: total })
      });
      // Code accepté : on garde le résultat (code, pourcentage, minimum)
      if (response.ok) {
        setPromo(await response.json());
        return;
      }
      // Code refusé : on enlève l'ancien code
      setPromo(null);
      // Message selon la réponse du serveur
      if (response.status === 401) {
        setErreurPromo("Connectez-vous pour utiliser un code promo.");
      } else if (response.status === 400) {
        setErreurPromo("Le montant de la commande est trop petit pour ce code.");
      } else {
        setErreurPromo("Code promo invalide ou expiré.");
      }
    // Serveur injoignable
    } catch {
      setErreurPromo("Impossible de vérifier le code (serveur injoignable).");
    // Dans tous les cas, fin de la vérification
    } finally {
      setVerification(false);
    }
  }

  // Retire le code promo appliqué
  function retirerCode() {
    // Plus de code appliqué
    setPromo(null);
    // Champ vidé
    setCodeSaisi("");
    // Plus de message
    setErreurPromo("");
  }

  // Validation de la commande
  // Appelée au clic sur « Valider ma commande »
  async function validerCommande() {
    // Efface l'ancien message d'erreur
    setErreur("");

    // Panier vide...
    if (panier.length === 0) {
      // ... message...
      setErreur("Votre panier est vide !");
      // ... et arrêt
      return;
    }

    // Aucun mode choisi...
    if (!modeReception) {
      // ... message...
      setErreur("Veuillez choisir un mode de réception.");
      // ... et arrêt
      return;
    }

    // Si c'est une livraison...
    if (
      // ... (condition 1)
      modeReception === "LIVRAISON" &&
      // ... et que la rue ou la ville est vide
      (!rue.trim() || !ville.trim())
    ) {
      // Message...
      setErreur("Veuillez saisir votre adresse et votre ville.");
      // ... et arrêt
      return;
    }

    // Fonction d'enregistrement absente...
    if (!onValider) {
      // ... message...
      setErreur("Le service de commande n'est pas encore connecté.");
      // ... et arrêt
      return;
    }

    // Essaie d'enregistrer
    try {
      // Affiche « Validation en cours... »
      setChargement(true);

      // Appelle la fonction d'App.jsx (POST /api/commandes) et attend la fin
      await onValider(
        // panier
        panier,
        // mode
        modeReception,
        // adresse
        adresseLivraison,
        // code promo (null si aucun ou si le minimum n'est plus atteint)
        promoValide ? promo.code : null
      );
    // En cas d'erreur...
    } catch {
      // ... message
      setErreur("Impossible de valider la commande.");
    // Dans tous les cas...
    } finally {
      // ... on enlève l'état de chargement
      setChargement(false);
    }
  }

  // Renvoie le JSX de la page
  return (
    <div className="commande-container">
      {/* Boîte centrale */}
      <div className="commande-box">

        {/* Titre */}
        <h1>Validation de la commande</h1>

        {/* Sous-titre */}
        <h2>Récapitulatif de votre commande</h2>

        {/* Si le panier est vide on affiche un message, sinon un tableau */}
        {panier.length === 0 ? (
          <p>Votre panier est vide.</p>
        ) : (
          <table className="commande-table">
            {/* En-tête du tableau */}
            <thead>
              <tr>
                {/* Colonne pizza */}
                <th>Pizza</th>
                {/* Colonne prix */}
                <th>Prix</th>
                {/* Colonne quantité */}
                <th>Quantité</th>
                {/* Colonne sous-total */}
                <th>Sous-total</th>
                {/* Colonne du bouton supprimer */}
                <th></th>
              </tr>
            </thead>

            {/* Corps du tableau */}
            <tbody>
              {/* Une ligne par pizza */}
              {panier.map((pizza) => (
                <tr key={pizza.cartId || pizza.id}>
                  {/* Cellule : nom et personnalisation */}
                  <td>
                    {/* Nom */}
                    <strong>{pizza.nom}</strong>
                    <br />
                    {/* Taille */}
                    <small>
                      Taille : {pizza.taille || "Moyenne"}
                    </small>
                    <br />
                    {/* Pâte */}
                    <small>
                      Pâte : {pizza.pate || "Fine"}
                    </small>
                    <br />
                    {/* Garnitures, ou « Aucune » */}
                    <small>
                      Garnitures :{" "}
                      {pizza.garnitures?.length
                        ? pizza.garnitures.join(", ")
                        : "Aucune"}
                    </small>
                  </td>

                  {/* Cellule : prix unitaire */}
                  <td>
                    {Number(pizza.prix).toFixed(3)} DT
                  </td>

                  {/* Cellule : quantité */}
                  <td>
                    {/* Boutons - et + */}
                    <div className="quantite-controle">
                      {/* Bouton - (désactivé à 1) */}
                      <button
                        type="button"
                        onClick={() =>
                          onModifierQuantite(
                            pizza.cartId || pizza.id,
                            -1
                          )
                        }
                        disabled={pizza.quantite <= 1}
                      >
                        -
                      </button>

                      {/* Quantité actuelle */}
                      <span>{pizza.quantite}</span>

                      {/* Bouton + */}
                      <button
                        type="button"
                        onClick={() =>
                          onModifierQuantite(
                            pizza.cartId || pizza.id,
                            1
                          )
                        }
                      >
                        +
                      </button>
                    </div>
                  </td>

                  {/* Cellule : sous-total (prix x quantité) */}
                  <td>
                    {(
                      Number(pizza.prix) * pizza.quantite
                    ).toFixed(3)} DT
                  </td>

                  {/* Cellule : suppression */}
                  <td>
                    {/* Bouton qui retire la pizza du panier */}
                    <button
                      type="button"
                      className="btn-supprimer"
                      onClick={() =>
                        onSupprimer(pizza.cartId || pizza.id)
                      }
                    >
                      ❌
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        {/* Mode de réception */}
        {/* Groupe de choix du mode de réception */}
        <fieldset className="reception">
          {/* Titre du groupe */}
          <legend>Mode de réception</legend>

          {/* Choix 1 : livraison */}
          <label>
            {/* Bouton radio LIVRAISON */}
            <input
              type="radio"
              name="modeReception"
              value="LIVRAISON"
              checked={modeReception === "LIVRAISON"}
              onChange={(e) =>
                setModeReception(e.target.value)
              }
            />
            Livraison à domicile
          </label>

          {/* Choix 2 : retrait */}
          <label>
            {/* Bouton radio RETRAIT */}
            <input
              type="radio"
              name="modeReception"
              value="RETRAIT"
              checked={modeReception === "RETRAIT"}
              onChange={(e) =>
                setModeReception(e.target.value)
              }
            />
            Retrait sur place
          </label>
        </fieldset>

        {/* Adresse de livraison */}
        {/* Champs d'adresse, seulement pour une livraison */}
        {modeReception === "LIVRAISON" && (
          <div className="adresse-livraison">
            {/* Champ rue */}
            <input
              type="text"
              placeholder="Adresse (numéro et rue)"
              aria-label="Adresse"
              maxLength={150}
              value={rue}
              onChange={(e) => setRue(e.target.value)}
            />

            {/* Champ ville */}
            <input
              type="text"
              placeholder="Ville"
              aria-label="Ville"
              maxLength={80}
              value={ville}
              onChange={(e) => setVille(e.target.value)}
            />
          </div>
        )}

        {/* Rappel du mode choisi */}
        {modeReception && (
          <p className="reception-recap">
            {modeReception === "LIVRAISON"
              ? `Livraison à : ${
                  adresseLivraison || "adresse à saisir"
                }`
              : "Vous retirerez votre commande sur place."}
          </p>
        )}

        {/* Total */}
        {/* Total du panier */}
        {/* Code promo */}
        <div className="promo-zone">
          {/* Titre de la zone */}
          <label htmlFor="code-promo">🎟️ Code promo</label>

          {/* Code déjà appliqué : badge + bouton Retirer */}
          {promo ? (
            <div className={`promo-applique ${promoValide ? "" : "promo-attente"}`}>
              <span>
                <strong>{promo.code}</strong> : -{promo.pourcentage} %
                {/* Si le panier est passé sous le minimum du code */}
                {!promoValide && (
                  <small> (commande minimum : {Number(promo.minimum).toFixed(3)} DT)</small>
                )}
              </span>
              <button type="button" className="promo-retirer" onClick={retirerCode}>
                Retirer
              </button>
            </div>
          ) : (
            // Pas de code : champ + bouton Appliquer
            <div className="promo-saisie">
              <input
                id="code-promo"
                type="text"
                placeholder="Ex : PIZZA10"
                maxLength={30}
                value={codeSaisi}
                // Le code s'écrit en majuscules
                onChange={(e) => setCodeSaisi(e.target.value.toUpperCase())}
                // Entrée = Appliquer
                onKeyDown={(e) => e.key === "Enter" && appliquerCode()}
              />
              <button
                type="button"
                onClick={appliquerCode}
                disabled={verification || panier.length === 0}
              >
                {verification ? "..." : "Appliquer"}
              </button>
            </div>
          )}

          {/* Message d'erreur du code */}
          {erreurPromo && <p className="promo-erreur">{erreurPromo}</p>}
        </div>

        {/* Total : avec la remise si un code est appliqué */}
        <div className="commande-total">
          {remise > 0 ? (
            <>
              {/* Ancien total barré */}
              <span className="total-barre">{total.toFixed(3)} DT</span>
              {/* Remise */}
              <span className="total-remise">Remise : -{remise.toFixed(3)} DT</span>
              {/* Nouveau total */}
              <span>Montant total : {totalFinal.toFixed(3)} DT</span>
            </>
          ) : (
            <>Montant total : {total.toFixed(3)} DT</>
          )}
        </div>

        {/* Message d'erreur s'il y en a un */}
        {erreur && (
          <p className="commande-erreur">{erreur}</p>
        )}

        {/* Valider */}
        {/* Bouton de validation (désactivé pendant l'envoi ou si le panier est vide) */}
        <button
          type="button"
          className="btn-valider"
          onClick={validerCommande}
          disabled={chargement || panier.length === 0}
        >
          {chargement
            ? "Validation en cours..."
            : "Valider ma commande"}
        </button>

        {/* Retour à mon espace */}
        {/* Bouton de retour à l'espace personnel */}
        <button
          type="button"
          className="btn-retour"
          onClick={onRetour}
        >
          Retour à mon espace
        </button>

      </div>
    </div>
  );
}

// Exporte le composant
export default ValidationCommande;
