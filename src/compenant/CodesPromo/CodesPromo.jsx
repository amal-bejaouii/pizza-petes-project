// Fichier : CodesPromo/CodesPromo.jsx
// Code promo : message de bienvenue (après l'inscription) et carte « Mes codes promo » de l'espace personnel.
// Hooks React : état et effet
import { useEffect, useState } from "react";
// Styles des deux composants
import "./CodesPromo.css";

// Adresse de l'API des codes promo
const API_PROMO = "http://localhost:8080/api/promo";

// Copie un code dans le presse-papiers ; renvoie vrai si ça a marché
async function copier(code) {
  // try : le navigateur peut refuser l'accès au presse-papiers
  try {
    // Écrit le code dans le presse-papiers
    await navigator.clipboard.writeText(code);
    return true;
  // Refusé : on renvoie faux
  } catch {
    return false;
  }
}

// Texte de la condition d'un code (« dès 30.000 DT », « jusqu'au 31/01/2027 »)
function condition(promo) {
  // Liste des morceaux du texte
  const morceaux = [];
  // Montant minimum, s'il y en a un
  if (Number(promo.minimum) > 0) morceaux.push(`dès ${Number(promo.minimum).toFixed(3)} DT`);
  // Date de fin, s'il y en a une (AAAA-MM-JJ devient JJ/MM/AAAA)
  if (promo.date_fin) morceaux.push(`jusqu'au ${promo.date_fin.split("-").reverse().join("/")}`);
  // Morceaux séparés par « , » ou « sur toute commande »
  return morceaux.length ? morceaux.join(", ") : "sur toute commande";
}

// Fenêtre de bienvenue : donne le code offert au nouveau client
export function BienvenuePromo({ prenom, onFermer }) {
  // État : code de bienvenue reçu du serveur (null tant qu'il n'est pas chargé)
  const [promo, setPromo] = useState(null);
  // État : vrai juste après la copie (le bouton affiche « Copié ✓ »)
  const [copie, setCopie] = useState(false);

  // Au chargement : demande le code de bienvenue (GET /api/promo/bienvenue)
  useEffect(() => {
    fetch(`${API_PROMO}/bienvenue`)
      // Lit le JSON si la réponse est bonne
      .then((r) => (r.ok ? r.json() : null))
      // Garde le code
      .then(setPromo)
      // Serveur injoignable : pas de fenêtre
      .catch(() => setPromo(null));
  }, []);

  // Pas de code (désactivé, expiré ou serveur éteint) : rien à afficher
  if (!promo) return null;

  // Fenêtre par-dessus la page
  return (
    <div className="bienvenue-fond" role="dialog" aria-modal="true" aria-labelledby="bienvenue-titre">
      <div className="bienvenue-boite">
        {/* Confettis animés */}
        <div className="confettis" aria-hidden="true">
          {Array.from({ length: 14 }, (_, i) => (
            <span key={i} style={{ "--i": i }}></span>
          ))}
        </div>

        {/* Pizza qui tourne */}
        <div className="bienvenue-pizza" aria-hidden="true">🍕</div>
        {/* Titre */}
        <h2 id="bienvenue-titre">Bienvenue{prenom ? ` ${prenom}` : ""} !</h2>
        {/* Texte */}
        <p>
          Merci pour votre inscription. Voici votre cadeau :{" "}
          <strong>-{promo.pourcentage}{"\u00a0"}%</strong> sur votre première commande {condition(promo)}.
        </p>

        {/* Ticket avec le code */}
        <div className="ticket">
          <span className="ticket-code">{promo.code}</span>
          <button
            type="button"
            onClick={async () => setCopie(await copier(promo.code))}
          >
            {copie ? "Copié ✓" : "Copier"}
          </button>
        </div>

        {/* Rappel */}
        <small>Saisissez ce code dans votre panier, au moment de valider la commande.</small>

        {/* Bouton de fermeture */}
        <button type="button" className="bienvenue-ok" onClick={onFermer}>
          Super, merci !
        </button>
      </div>
    </div>
  );
}

// Carte « Mes codes promo » de l'espace personnel
export function MesCodesPromo() {
  // État : liste des codes valides (null tant qu'elle n'est pas chargée)
  const [codes, setCodes] = useState(null);
  // État : code qui vient d'être copié
  const [codeCopie, setCodeCopie] = useState("");

  // Au chargement : demande les codes valides (GET /api/promo/mes-codes, avec la session)
  useEffect(() => {
    fetch(`${API_PROMO}/mes-codes`, { credentials: "include" })
      // Lit le JSON si la réponse est bonne
      .then((r) => (r.ok ? r.json() : []))
      // Garde la liste
      .then(setCodes)
      // Serveur injoignable : liste vide
      .catch(() => setCodes([]));
  }, []);

  // Pas encore chargé ou aucun code : rien à afficher
  if (!codes || codes.length === 0) return null;

  // Copie un code et affiche « Copié ✓ » pendant 1,5 s
  async function copierCode(code) {
    if (await copier(code)) {
      setCodeCopie(code);
      setTimeout(() => setCodeCopie(""), 1500);
    }
  }

  // Section avec un ticket par code
  return (
    <section className="mes-codes">
      {/* Titre */}
      <h2>🎟️ Mes codes promo</h2>
      {/* Explication */}
      <p>Saisissez un code dans votre panier pour obtenir la réduction.</p>

      {/* Grille des tickets */}
      <div className="mes-codes-grille">
        {codes.map((promo, i) => (
          // --i décale l'apparition de chaque ticket
          <div className="ticket ticket-carte" key={promo.code} style={{ "--i": i }}>
            {/* Réduction */}
            <span className="ticket-pourcentage">-{promo.pourcentage}{"\u00a0"}%</span>
            {/* Code */}
            <span className="ticket-code">{promo.code}</span>
            {/* Condition */}
            <small>{condition(promo)}</small>
            {/* Bouton Copier */}
            <button type="button" onClick={() => copierCode(promo.code)}>
              {codeCopie === promo.code ? "Copié ✓" : "Copier"}
            </button>
          </div>
        ))}
      </div>
    </section>
  );
}
