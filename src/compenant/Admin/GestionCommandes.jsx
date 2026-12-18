import { useCallback, useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import "./GestionCommandes.css";

const API = "http://localhost:8080/api/admin";

const LIBELLES_STATUT = {
  "Confirmee": "Confirmée",
  "En preparation": "En préparation",
  "Prete": "Prête",
  "En livraison": "En livraison",
  "Livree": "Livrée",
  "Recuperee": "Récupérée",
  "Annulee": "Annulée"
};

const TERMINES = ["Livree", "Recuperee", "Annulee"];

// T53 : filtres de la liste
const FILTRES = [
  { valeur: "TOUTES", libelle: "Toutes" },
  { valeur: "A_AFFECTER", libelle: "À affecter" },
  { valeur: "EN_COURS", libelle: "En cours" },
  { valeur: "TERMINEES", libelle: "Terminées" },
  { valeur: "ANNULEES", libelle: "Annulées" }
];

function aAffecter(c) {
  return c.modeReception === "LIVRAISON"
    && !c.livreurId
    && !TERMINES.includes(c.statut);
}

function classeStatut(statut) {
  return "statut statut-" + statut.replace(/\s+/g, "-").toLowerCase();
}

// US29 : gestion des commandes ; US30 : affectation aux livreurs
function GestionCommandes() {

  const navigate = useNavigate();

  const [commandes, setCommandes] = useState(null);
  const [livreurs, setLivreurs] = useState([]);
  const [filtre, setFiltre] = useState("TOUTES");
  const [mode, setMode] = useState("TOUS");
  const [recherche, setRecherche] = useState("");
  const [detail, setDetail] = useState(null);
  const [nouveauStatut, setNouveauStatut] = useState("");
  const [livreurChoisi, setLivreurChoisi] = useState("");
  const [message, setMessage] = useState("");
  const [erreur, setErreur] = useState("");

  const appeler = useCallback(async (url, options = {}) => {
    const response = await fetch(url, { credentials: "include", ...options });

    if (response.status === 401) {
      navigate("/login-admin", { replace: true });
      return null;
    }

    const data = await response.json().catch(() => null);

    if (!response.ok) {
      throw new Error(data?.message || "Opération impossible.");
    }

    return data;
  }, [navigate]);

  const charger = useCallback(async () => {
    try {
      const [listeCommandes, listeLivreurs] = await Promise.all([
        appeler(`${API}/commandes`),
        appeler(`${API}/livreurs`)
      ]);

      if (listeCommandes) {
        setCommandes(listeCommandes);
      }
      if (listeLivreurs) {
        setLivreurs(listeLivreurs);
      }
    } catch (e) {
      setErreur(e.message);
    }
  }, [appeler]);

  useEffect(() => {
    async function chargerAuDemarrage() {
      await charger();
    }

    chargerAuDemarrage();
  }, [charger]);

  // T53 : consulter le détail d'une commande
  async function ouvrirDetail(id) {
    setMessage("");
    setErreur("");

    try {
      const commande = await appeler(`${API}/commandes/${id}`);
      if (commande) {
        setDetail(commande);
        setNouveauStatut(commande.statut);
        setLivreurChoisi(commande.livreurId ? String(commande.livreurId) : "");
      }
    } catch (e) {
      setErreur(e.message);
    }
  }

  // T54 : modifier le statut ou annuler
  async function changerStatut(statut) {
    if (statut === "Annulee"
      && !window.confirm(`Annuler la commande n° ${detail.id} ?`)) {
      return;
    }

    setMessage("");
    setErreur("");

    try {
      const data = await appeler(`${API}/commandes/${detail.id}/statut`, {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ statut })
      });

      if (data) {
        setMessage(data.message);
        await charger();
        await ouvrirDetail(detail.id);
        setMessage(data.message);
      }
    } catch (e) {
      setErreur(e.message);
    }
  }

  // US30 (T56, T57) : affecter la commande à un livreur
  async function affecter() {
    setMessage("");
    setErreur("");

    try {
      const data = await appeler(`${API}/commandes/${detail.id}/livreur`, {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          livreurId: livreurChoisi ? Number(livreurChoisi) : null
        })
      });

      if (data) {
        await charger();
        await ouvrirDetail(detail.id);
        setMessage(data.message);
      }
    } catch (e) {
      setErreur(e.message);
    }
  }

  if (!commandes) {
    return (
      <p className="cmd-loading">{erreur || "Chargement..."}</p>
    );
  }

  const texte = recherche.trim().toLowerCase();

  const commandesAffichees = commandes.filter((c) => {
    if (filtre === "A_AFFECTER" && !aAffecter(c)) return false;
    if (filtre === "EN_COURS" && TERMINES.includes(c.statut)) return false;
    if (filtre === "TERMINEES"
      && !["Livree", "Recuperee"].includes(c.statut)) return false;
    if (filtre === "ANNULEES" && c.statut !== "Annulee") return false;
    if (mode !== "TOUS" && c.modeReception !== mode) return false;

    if (!texte) return true;

    return [String(c.id), c.client, c.clientTelephone, c.livreur]
      .some((v) => (v || "").toLowerCase().includes(texte));
  });

  const nombreAAffecter = commandes.filter(aAffecter).length;
  const termine = detail && TERMINES.includes(detail.statut);

  return (
    <div className="cmd-page">

      <div className="cmd-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Gestion des commandes</h2>

        <p className="cmd-resume">
          {commandes.length} commande(s) · {nombreAAffecter} à affecter
        </p>

        {message && <p className="cmd-message">{message}</p>}
        {erreur && <p className="cmd-erreur">{erreur}</p>}

        {/* T53 : détail d'une commande */}
        {detail && (
          <div className="cmd-detail">

            <div className="cmd-detail-entete">
              <h3>Commande n° {detail.id}</h3>
              <button
                className="cmd-fermer"
                onClick={() => setDetail(null)}
              >
                ✕
              </button>
            </div>

            <div className="cmd-detail-grille">
              <p>
                <strong>Client :</strong> {detail.client}
                {detail.clientTelephone && ` (${detail.clientTelephone})`}
              </p>
              <p>
                <strong>Date :</strong>{" "}
                {new Date(detail.date).toLocaleString("fr-FR")}
              </p>
              <p>
                <strong>Mode :</strong>{" "}
                {detail.modeReception === "RETRAIT"
                  ? "Retrait sur place"
                  : `Livraison — ${detail.adresseLivraison || "adresse non renseignée"}`}
              </p>
              <p>
                <strong>Statut :</strong>{" "}
                <span className={classeStatut(detail.statut)}>
                  {LIBELLES_STATUT[detail.statut] || detail.statut}
                </span>
              </p>
            </div>

            <table className="cmd-articles">
              <thead>
                <tr>
                  <th>Pizza</th>
                  <th>Personnalisation</th>
                  <th>Qté</th>
                  <th>Prix</th>
                </tr>
              </thead>
              <tbody>
                {detail.articles.map((a, i) => (
                  <tr key={i}>
                    <td>{a.pizzaNom}</td>
                    <td>
                      {a.taille}, pâte {a.pate}
                      {a.garnitures && <> · {a.garnitures}</>}
                    </td>
                    <td>{a.quantite}</td>
                    <td>
                      {(Number(a.prixUnitaire) * a.quantite).toFixed(3)} DT
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>

            <p className="cmd-total">
              Total : {Number(detail.total).toFixed(3)} DT
            </p>

            {termine ? (
              <p className="cmd-note">
                Cette commande est terminée : elle ne peut plus être modifiée.
              </p>
            ) : (
              <div className="cmd-gestion">

                {/* T54 : modifier le statut ou annuler */}
                <div className="cmd-bloc">
                  <h4>Statut</h4>
                  <div className="cmd-ligne">
                    <select
                      value={nouveauStatut}
                      onChange={(e) => setNouveauStatut(e.target.value)}
                    >
                      {detail.etapes.map((s) => (
                        <option key={s} value={s}>
                          {LIBELLES_STATUT[s] || s}
                        </option>
                      ))}
                    </select>
                    <button
                      onClick={() => changerStatut(nouveauStatut)}
                      disabled={nouveauStatut === detail.statut}
                    >
                      Mettre à jour
                    </button>
                  </div>
                  <button
                    className="cmd-annuler"
                    onClick={() => changerStatut("Annulee")}
                  >
                    Annuler la commande
                  </button>
                </div>

                {/* US30 : affectation à un livreur */}
                {detail.modeReception === "LIVRAISON" && (
                  <div className="cmd-bloc">
                    <h4>Livreur</h4>
                    <div className="cmd-ligne">
                      <select
                        value={livreurChoisi}
                        onChange={(e) => setLivreurChoisi(e.target.value)}
                      >
                        <option value="">— Aucun livreur —</option>
                        {livreurs.map((l) => (
                          <option key={l.id} value={l.id}>
                            {l.prenom} {l.nom} ({l.livraisons_en_cours} en cours)
                          </option>
                        ))}
                      </select>
                      <button
                        onClick={affecter}
                        disabled={
                          livreurChoisi === (detail.livreurId
                            ? String(detail.livreurId)
                            : "")
                        }
                      >
                        Affecter
                      </button>
                    </div>
                    {livreurs.length === 0 && (
                      <p className="cmd-note">
                        Aucun compte livreur : créez-en un dans la gestion
                        des utilisateurs.
                      </p>
                    )}
                  </div>
                )}

              </div>
            )}
          </div>
        )}

        <div className="cmd-outils">
          <div className="cmd-filtres">
            {FILTRES.map((f) => (
              <button
                key={f.valeur}
                className={filtre === f.valeur ? "actif" : ""}
                onClick={() => setFiltre(f.valeur)}
              >
                {f.libelle}
              </button>
            ))}
          </div>

          <div className="cmd-filtres-droite">
            <select value={mode} onChange={(e) => setMode(e.target.value)}>
              <option value="TOUS">Livraison et retrait</option>
              <option value="LIVRAISON">Livraison</option>
              <option value="RETRAIT">Retrait</option>
            </select>

            <input
              placeholder="N°, client, téléphone, livreur..."
              value={recherche}
              onChange={(e) => setRecherche(e.target.value)}
            />
          </div>
        </div>

        {/* T52 et T55 : liste des commandes */}
        {commandesAffichees.length === 0 ? (
          <p className="cmd-vide">Aucune commande.</p>
        ) : (
          <div className="cmd-tableau">
            <table>
              <thead>
                <tr>
                  <th>N°</th>
                  <th>Date</th>
                  <th>Client</th>
                  <th>Mode</th>
                  <th>Total</th>
                  <th>Statut</th>
                  <th>Livreur</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                {commandesAffichees.map((c) => (
                  <tr
                    key={c.id}
                    className={detail?.id === c.id ? "selection" : ""}
                  >
                    <td>{c.id}</td>
                    <td>
                      {new Date(c.date).toLocaleString("fr-FR", {
                        dateStyle: "short",
                        timeStyle: "short"
                      })}
                    </td>
                    <td>{c.client}</td>
                    <td>
                      {c.modeReception === "RETRAIT" ? "Retrait" : "Livraison"}
                    </td>
                    <td>{Number(c.total).toFixed(3)} DT</td>
                    <td>
                      <span className={classeStatut(c.statut)}>
                        {LIBELLES_STATUT[c.statut] || c.statut}
                      </span>
                    </td>
                    <td>
                      {c.modeReception === "RETRAIT"
                        ? "—"
                        : c.livreur || (
                          aAffecter(c)
                            ? <span className="a-affecter">À affecter</span>
                            : "—"
                        )}
                    </td>
                    <td>
                      <button
                        className="cmd-voir"
                        onClick={() => ouvrirDetail(c.id)}
                      >
                        Gérer
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        <button
          className="cmd-retour"
          onClick={() => navigate("/espace-admin")}
        >
          Retour à l'espace administrateur
        </button>

      </div>

    </div>
  );
}

export default GestionCommandes;
