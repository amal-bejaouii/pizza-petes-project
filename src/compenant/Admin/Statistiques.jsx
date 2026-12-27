import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import "./Statistiques.css";

const PERIODES = [
  { valeur: 7, libelle: "7 derniers jours" },
  { valeur: 30, libelle: "30 derniers jours" },
  { valeur: 0, libelle: "Depuis le début" }
];

function formatDT(valeur) {
  return `${Number(valeur).toFixed(3)} DT`;
}

function formatJour(jour) {
  return new Date(`${jour}T00:00:00`).toLocaleDateString("fr-FR", {
    day: "2-digit",
    month: "2-digit"
  });
}

// US31 (T60) : tableau de bord des statistiques
function Statistiques() {

  const navigate = useNavigate();

  const [jours, setJours] = useState(30);
  const [stats, setStats] = useState(null);
  const [erreur, setErreur] = useState("");
  const [survol, setSurvol] = useState(null);
  const [avis, setAvis] = useState(null);

  useEffect(() => {

    async function chargerStatistiques() {
      try {
        const response = await fetch(
          `http://localhost:8080/api/admin/statistiques?jours=${jours}`,
          { credentials: "include" }
        );

        if (response.status === 401) {
          navigate("/login-admin", { replace: true });
          return;
        }

        if (!response.ok) {
          throw new Error();
        }

        setStats(await response.json());
        setErreur("");

        // Bonus : note moyenne et derniers avis des clients
        const reponseAvis = await fetch(
          "http://localhost:8080/api/admin/avis",
          { credentials: "include" }
        );
        if (reponseAvis.ok) {
          setAvis(await reponseAvis.json());
        }

      } catch {
        setErreur("Impossible de charger les statistiques.");
      }
    }

    chargerStatistiques();

  }, [jours, navigate]);

  if (!stats) {
    return <p className="stats-loading">{erreur || "Chargement..."}</p>;
  }

  const { resume, topPizzas, ventesParJour } = stats;

  const maxVentesJour = Math.max(
    1,
    ...ventesParJour.map((j) => Number(j.ventes))
  );
  const maxQuantite = Math.max(
    1,
    ...topPizzas.map((p) => Number(p.quantite))
  );

  const totalModes = Number(resume.livraisons) + Number(resume.retraits);
  const partLivraison = totalModes === 0
    ? 0
    : Math.round((Number(resume.livraisons) / totalModes) * 100);

  return (
    <div className="stats-page">

      <div className="stats-box">

        <h1>🍕 Pizza Pete's</h1>

        <h2>Statistiques</h2>

        {/* Choix de la période */}
        <div className="stats-periodes">
          {PERIODES.map((p) => (
            <button
              key={p.valeur}
              className={jours === p.valeur ? "actif" : ""}
              onClick={() => setJours(p.valeur)}
            >
              {p.libelle}
            </button>
          ))}
        </div>

        {erreur && <p className="stats-erreur">{erreur}</p>}

        {/* T58 : ventes et nombre de commandes */}
        <div className="stats-tuiles">
          <div className="stats-tuile">
            <span className="stats-libelle">Chiffre d'affaires</span>
            <strong>{formatDT(resume.ventes)}</strong>
          </div>
          <div className="stats-tuile">
            <span className="stats-libelle">Commandes</span>
            <strong>{resume.commandes}</strong>
          </div>
          <div className="stats-tuile">
            <span className="stats-libelle">Panier moyen</span>
            <strong>{formatDT(resume.panier_moyen)}</strong>
          </div>
          <div className="stats-tuile">
            <span className="stats-libelle">Livraisons / retraits</span>
            <strong>
              {resume.livraisons} / {resume.retraits}
            </strong>
            <span className="stats-sous">
              {partLivraison} % en livraison
            </span>
          </div>
          <div className="stats-tuile">
            <span className="stats-libelle">Terminées</span>
            <strong>{resume.terminees}</strong>
          </div>
          <div className="stats-tuile">
            <span className="stats-libelle">Annulées</span>
            <strong>{resume.annulees}</strong>
          </div>
        </div>

        {/* Ventes par jour */}
        <section className="stats-section">
          <h3>
            Ventes par jour
            <span className="stats-sous">
              {" "}({ventesParJour.length} derniers jours, hors annulées)
            </span>
          </h3>

          <div
            className="stats-colonnes"
            role="img"
            aria-label="Graphique des ventes par jour"
          >
            {ventesParJour.map((j) => {
              const hauteur = (Number(j.ventes) / maxVentesJour) * 100;

              return (
                <div
                  key={j.jour}
                  className="stats-colonne-zone"
                  onMouseEnter={() => setSurvol(j)}
                  onMouseLeave={() => setSurvol(null)}
                >
                  <div
                    className="stats-colonne"
                    style={{ height: `${Math.max(hauteur, 0)}%` }}
                  />
                  {survol?.jour === j.jour && (
                    <div className="stats-infobulle">
                      <strong>{formatJour(j.jour)}</strong>
                      <span>{formatDT(j.ventes)}</span>
                      <span>{j.commandes} commande(s)</span>
                    </div>
                  )}
                </div>
              );
            })}
          </div>

          <div className="stats-axe">
            <span>{formatJour(ventesParJour[0].jour)}</span>
            <span>
              {formatJour(ventesParJour[ventesParJour.length - 1].jour)}
            </span>
          </div>

          <details className="stats-tableau">
            <summary>Voir les chiffres en tableau</summary>
            <table>
              <thead>
                <tr>
                  <th>Jour</th>
                  <th>Commandes</th>
                  <th>Ventes</th>
                </tr>
              </thead>
              <tbody>
                {ventesParJour.map((j) => (
                  <tr key={j.jour}>
                    <td>{formatJour(j.jour)}</td>
                    <td>{j.commandes}</td>
                    <td>{formatDT(j.ventes)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </details>
        </section>

        {/* T59 : pizzas les plus commandées */}
        <section className="stats-section">
          <h3>Pizzas les plus commandées</h3>

          {topPizzas.length === 0 ? (
            <p className="stats-vide">Aucune pizza commandée sur la période.</p>
          ) : (
            <ul className="stats-barres">
              {topPizzas.map((p, index) => (
                <li key={p.nom}>
                  <span className="stats-rang">{index + 1}.</span>
                  <span className="stats-nom">{p.nom}</span>
                  <div className="stats-barre-fond">
                    <div
                      className="stats-barre"
                      style={{
                        width: `${(Number(p.quantite) / maxQuantite) * 100}%`
                      }}
                    />
                  </div>
                  <span className="stats-valeur">
                    {p.quantite} · {formatDT(p.ventes)}
                  </span>
                </li>
              ))}
            </ul>
          )}
        </section>

        {/* Bonus : avis des clients */}
        {avis && (
          <section className="stats-section">
            <h3>Avis des clients</h3>

            {Number(avis.nombre) === 0 ? (
              <p className="stats-vide">Aucun avis pour le moment.</p>
            ) : (
              <>
                <p className="stats-avis-moyenne">
                  {"★".repeat(Math.round(Number(avis.moyenne)))}
                  {"☆".repeat(5 - Math.round(Number(avis.moyenne)))}{" "}
                  <strong>{Number(avis.moyenne).toFixed(1)} / 5</strong>{" "}
                  <span className="stats-sous">({avis.nombre} avis)</span>
                </p>

                <ul className="stats-avis">
                  {avis.avis.map((a) => (
                    <li key={a.commandeId}>
                      <span className="stats-avis-etoiles">
                        {"★".repeat(a.note)}{"☆".repeat(5 - a.note)}
                      </span>{" "}
                      <strong>{a.client}</strong> · commande n° {a.commandeId}
                      {a.commentaire && <div>« {a.commentaire} »</div>}
                    </li>
                  ))}
                </ul>
              </>
            )}
          </section>
        )}

        <button
          className="stats-retour"
          onClick={() => navigate("/espace-admin")}
        >
          Retour à l'espace administrateur
        </button>

      </div>

    </div>
  );
}

export default Statistiques;
