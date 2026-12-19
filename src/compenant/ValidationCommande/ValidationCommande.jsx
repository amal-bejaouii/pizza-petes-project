
import { useState } from "react";
import "./ValidationCommande.css";

function ValidationCommande({
  panier = [],
  onRetour,
  onValider,
  onModifierQuantite,
  onSupprimer
}) {
  const [erreur, setErreur] = useState("");
  const [chargement, setChargement] = useState(false);

  // Mode de réception et adresse de livraison
  const [modeReception, setModeReception] = useState("");
  const [rue, setRue] = useState("");
  const [ville, setVille] = useState("");

  const adresseLivraison =
    modeReception === "LIVRAISON"
      ? [rue.trim(), ville.trim()].filter(Boolean).join(", ")
      : "";

  // Calcul du montant total
  const total = panier.reduce(
    (somme, pizza) =>
      somme + Number(pizza.prix) * pizza.quantite,
    0
  );

  // Validation de la commande
  async function validerCommande() {
    setErreur("");

    if (panier.length === 0) {
      setErreur("Votre panier est vide !");
      return;
    }

    if (!modeReception) {
      setErreur("Veuillez choisir un mode de réception.");
      return;
    }

    if (
      modeReception === "LIVRAISON" &&
      (!rue.trim() || !ville.trim())
    ) {
      setErreur("Veuillez saisir votre adresse et votre ville.");
      return;
    }

    if (!onValider) {
      setErreur("Le service de commande n'est pas encore connecté.");
      return;
    }

    try {
      setChargement(true);

      await onValider(
        panier,
        modeReception,
        adresseLivraison
      );
    } catch {
      setErreur("Impossible de valider la commande.");
    } finally {
      setChargement(false);
    }
  }

  return (
    <div className="commande-container">
      <div className="commande-box">

        <h1>Validation de la commande</h1>

        <h2>Récapitulatif de votre commande</h2>

        {panier.length === 0 ? (
          <p>Votre panier est vide.</p>
        ) : (
          <table className="commande-table">
            <thead>
              <tr>
                <th>Pizza</th>
                <th>Prix</th>
                <th>Quantité</th>
                <th>Sous-total</th>
                <th></th>
              </tr>
            </thead>

            <tbody>
              {panier.map((pizza) => (
                <tr key={pizza.cartId || pizza.id}>
                  <td>
                    <strong>{pizza.nom}</strong>
                    <br />
                    <small>
                      Taille : {pizza.taille || "Moyenne"}
                    </small>
                    <br />
                    <small>
                      Pâte : {pizza.pate || "Fine"}
                    </small>
                    <br />
                    <small>
                      Garnitures :{" "}
                      {pizza.garnitures?.length
                        ? pizza.garnitures.join(", ")
                        : "Aucune"}
                    </small>
                  </td>

                  <td>
                    {Number(pizza.prix).toFixed(3)} DT
                  </td>

                  <td>
                    <div className="quantite-controle">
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

                      <span>{pizza.quantite}</span>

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

                  <td>
                    {(
                      Number(pizza.prix) * pizza.quantite
                    ).toFixed(3)} DT
                  </td>

                  <td>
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
        <fieldset className="reception">
          <legend>Mode de réception</legend>

          <label>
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

          <label>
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
        {modeReception === "LIVRAISON" && (
          <div className="adresse-livraison">
            <input
              type="text"
              placeholder="Adresse (numéro et rue)"
              aria-label="Adresse"
              maxLength={150}
              value={rue}
              onChange={(e) => setRue(e.target.value)}
            />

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
        <div className="commande-total">
          Montant total : {total.toFixed(3)} DT
        </div>

        {erreur && (
          <p className="commande-erreur">{erreur}</p>
        )}

        {/* Valider */}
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

export default ValidationCommande;
