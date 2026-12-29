// Fichier : Admin/Statistiques.jsx
// US31 : tableau de bord des statistiques (chiffres, graphique des ventes, top pizzas) et avis des clients.
// Hooks React
import { useEffect, useState } from "react";
// Navigation
import { useNavigate } from "react-router-dom";
// Styles de la page
import "./Statistiques.css";

// Périodes proposées :
const PERIODES = [
  // 7 jours
  { valeur: 7, libelle: "7 derniers jours" },
  // 30 jours
  { valeur: 30, libelle: "30 derniers jours" },
  // tout l'historique (0)
  { valeur: 0, libelle: "Depuis le début" }
];

// Affiche un montant avec 3 décimales et « DT »
function formatDT(valeur) {
  // Exemple : 12.5 donne « 12.500 DT »
  return `${Number(valeur).toFixed(3)} DT`;
}

// Affiche une date « AAAA-MM-JJ » en « JJ/MM »
function formatJour(jour) {
  // Crée la date à minuit et la formate en français...
  return new Date(`${jour}T00:00:00`).toLocaleDateString("fr-FR", {
    // ... jour sur 2 chiffres...
    day: "2-digit",
    // ... mois sur 2 chiffres
    month: "2-digit"
  });
}

// US31 (T60) : tableau de bord des statistiques
// Composant des statistiques
function Statistiques() {

  // Fonction pour changer de page
  const navigate = useNavigate();

  // État : période choisie (30 jours par défaut)
  const [jours, setJours] = useState(30);
  // État : statistiques reçues (null avant la réponse)
  const [stats, setStats] = useState(null);
  // État : message d'erreur
  const [erreur, setErreur] = useState("");
  // État : jour survolé dans le graphique (pour l'infobulle)
  const [survol, setSurvol] = useState(null);
  // État : avis des clients
  const [avis, setAvis] = useState(null);

  // Effet exécuté au chargement et à chaque changement de période
  useEffect(() => {

    // Charge les statistiques
    async function chargerStatistiques() {
      // try : gestion des erreurs
      try {
        // Appelle...
        const response = await fetch(
          // ... GET /api/admin/statistiques?jours=...
          `http://localhost:8080/api/admin/statistiques?jours=${jours}`,
          // ... avec le cookie de session
          { credentials: "include" }
        );

        // 401 : pas connecté comme administrateur...
        if (response.status === 401) {
          // ... retour à la connexion admin
          navigate("/login-admin", { replace: true });
          // Arrêt
          return;
        }

        // Autre erreur...
        if (!response.ok) {
          // ... on passe dans le catch
          throw new Error();
        }

        // Lit le JSON et enregistre les statistiques
        setStats(await response.json());
        // Efface l'erreur
        setErreur("");

        // Bonus : note moyenne et derniers avis des clients
        // Appelle...
        const reponseAvis = await fetch(
          // ... GET /api/admin/avis...
          "http://localhost:8080/api/admin/avis",
          // ... avec le cookie
          { credentials: "include" }
        );
        // Si la réponse est bonne...
        if (reponseAvis.ok) {
          // ... on enregistre les avis
          setAvis(await reponseAvis.json());
        }

      // Erreur...
      } catch {
        // ... message
        setErreur("Impossible de charger les statistiques.");
      }
    }

    // Lance le chargement
    chargerStatistiques();

  // Relancé quand la période change
  }, [jours, navigate]);

  // Pas encore de statistiques...
  if (!stats) {
    // ... on affiche l'erreur ou « Chargement... »
    return <p className="stats-loading">{erreur || "Chargement..."}</p>;
  }

  // Récupère les trois parties de la réponse
  const { resume, topPizzas, ventesParJour } = stats;

  // Plus grande vente d'un jour (au moins 1, pour éviter une division par 0) :
  const maxVentesJour = Math.max(
    // minimum 1...
    1,
    // ... ou le maximum des ventes
    ...ventesParJour.map((j) => Number(j.ventes))
  );
  // Plus grande quantité d'une pizza :
  const maxQuantite = Math.max(
    // minimum 1...
    1,
    // ... ou le maximum des quantités
    ...topPizzas.map((p) => Number(p.quantite))
  );

  // Nombre de livraisons + retraits
  const totalModes = Number(resume.livraisons) + Number(resume.retraits);
  // Pourcentage de livraisons :
  const partLivraison = totalModes === 0
    // 0 s'il n'y a aucune commande...
    ? 0
    // ... sinon livraisons / total x 100, arrondi
    : Math.round((Number(resume.livraisons) / totalModes) * 100);

  // Renvoie le JSX
  return (
    <div className="stats-page">

      {/* Boîte principale */}
      <div className="stats-box">

        {/* Nom du site */}
        <h1>🍕 Pizza Pete's</h1>

        {/* Titre */}
        <h2>Statistiques</h2>

        {/* Choix de la période */}
        {/* Boutons de période */}
        <div className="stats-periodes">
          {/* Un bouton par période */}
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

        {/* Message d'erreur */}
        {erreur && <p className="stats-erreur">{erreur}</p>}

        {/* T58 : ventes et nombre de commandes */}
        {/* Tuiles des chiffres principaux */}
        <div className="stats-tuiles">
          {/* Chiffre d'affaires */}
          <div className="stats-tuile">
            <span className="stats-libelle">Chiffre d'affaires</span>
            <strong>{formatDT(resume.ventes)}</strong>
          </div>
          {/* Nombre de commandes */}
          <div className="stats-tuile">
            <span className="stats-libelle">Commandes</span>
            <strong>{resume.commandes}</strong>
          </div>
          {/* Panier moyen */}
          <div className="stats-tuile">
            <span className="stats-libelle">Panier moyen</span>
            <strong>{formatDT(resume.panier_moyen)}</strong>
          </div>
          {/* Livraisons et retraits */}
          <div className="stats-tuile">
            <span className="stats-libelle">Livraisons / retraits</span>
            <strong>
              {resume.livraisons} / {resume.retraits}
            </strong>
            <span className="stats-sous">
              {partLivraison} % en livraison
            </span>
          </div>
          {/* Commandes terminées */}
          <div className="stats-tuile">
            <span className="stats-libelle">Terminées</span>
            <strong>{resume.terminees}</strong>
          </div>
          {/* Commandes annulées */}
          <div className="stats-tuile">
            <span className="stats-libelle">Annulées</span>
            <strong>{resume.annulees}</strong>
          </div>
        </div>

        {/* Ventes par jour */}
        {/* Section du graphique */}
        <section className="stats-section">
          {/* Titre avec le nombre de jours */}
          <h3>
            Ventes par jour
            <span className="stats-sous">
              {" "}({ventesParJour.length} derniers jours, hors annulées)
            </span>
          </h3>

          {/* Zone du graphique en colonnes */}
          <div
            className="stats-colonnes"
            role="img"
            aria-label="Graphique des ventes par jour"
          >
            {/* Une colonne par jour */}
            {ventesParJour.map((j) => {
              // Hauteur en pourcentage de la plus grande vente
              const hauteur = (Number(j.ventes) / maxVentesJour) * 100;

              // Renvoie la colonne
              return (
                <div
                  key={j.jour}
                  className="stats-colonne-zone"
                  onMouseEnter={() => setSurvol(j)}
                  onMouseLeave={() => setSurvol(null)}
                >
                  {/* Barre colorée de la colonne */}
                  <div
                    className="stats-colonne"
                    style={{ height: `${Math.max(hauteur, 0)}%` }}
                  />
                  {/* Infobulle affichée seulement pour le jour survolé */}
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

          {/* Axe sous le graphique */}
          <div className="stats-axe">
            {/* Premier jour */}
            <span>{formatJour(ventesParJour[0].jour)}</span>
            {/* Dernier jour */}
            <span>
              {formatJour(ventesParJour[ventesParJour.length - 1].jour)}
            </span>
          </div>

          {/* Tableau dépliable avec les mêmes chiffres */}
          <details className="stats-tableau">
            {/* Titre cliquable */}
            <summary>Voir les chiffres en tableau</summary>
            {/* Tableau */}
            <table>
              {/* En-tête */}
              <thead>
                <tr>
                  {/* Colonne jour */}
                  <th>Jour</th>
                  {/* Colonne commandes */}
                  <th>Commandes</th>
                  {/* Colonne ventes */}
                  <th>Ventes</th>
                </tr>
              </thead>
              {/* Corps du tableau */}
              <tbody>
                {/* Une ligne par jour */}
                {ventesParJour.map((j) => (
                  <tr key={j.jour}>
                    {/* Jour */}
                    <td>{formatJour(j.jour)}</td>
                    {/* Commandes */}
                    <td>{j.commandes}</td>
                    {/* Ventes */}
                    <td>{formatDT(j.ventes)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </details>
        </section>

        {/* T59 : pizzas les plus commandées */}
        {/* Section des meilleures pizzas */}
        <section className="stats-section">
          {/* Titre */}
          <h3>Pizzas les plus commandées</h3>

          {/* Aucune pizza : message ; sinon les barres */}
          {topPizzas.length === 0 ? (
            <p className="stats-vide">Aucune pizza commandée sur la période.</p>
          ) : (
            <ul className="stats-barres">
              {/* Une barre par pizza */}
              {topPizzas.map((p, index) => (
                <li key={p.nom}>
                  {/* Rang */}
                  <span className="stats-rang">{index + 1}.</span>
                  {/* Nom */}
                  <span className="stats-nom">{p.nom}</span>
                  {/* Fond de la barre */}
                  <div className="stats-barre-fond">
                    {/* Barre proportionnelle à la quantité */}
                    <div
                      className="stats-barre"
                      style={{
                        width: `${(Number(p.quantite) / maxQuantite) * 100}%`
                      }}
                    />
                  </div>
                  {/* Quantité et ventes */}
                  <span className="stats-valeur">
                    {p.quantite} · {formatDT(p.ventes)}
                  </span>
                </li>
              ))}
            </ul>
          )}
        </section>

        {/* Bonus : avis des clients */}
        {/* Section des avis, seulement si elle est chargée */}
        {avis && (
          <section className="stats-section">
            {/* Titre */}
            <h3>Avis des clients</h3>

            {/* Aucun avis : message ; sinon la moyenne et la liste */}
            {Number(avis.nombre) === 0 ? (
              <p className="stats-vide">Aucun avis pour le moment.</p>
            ) : (
              <>
                {/* Moyenne en étoiles et en chiffres */}
                <p className="stats-avis-moyenne">
                  {/* Étoiles pleines */}
                  {"★".repeat(Math.round(Number(avis.moyenne)))}
                  {/* Étoiles vides */}
                  {"☆".repeat(5 - Math.round(Number(avis.moyenne)))}{" "}
                  {/* Moyenne sur 5 */}
                  <strong>{Number(avis.moyenne).toFixed(1)} / 5</strong>{" "}
                  {/* Nombre d'avis */}
                  <span className="stats-sous">({avis.nombre} avis)</span>
                </p>

                {/* Liste des derniers avis */}
                <ul className="stats-avis">
                  {/* Un élément par avis */}
                  {avis.avis.map((a) => (
                    <li key={a.commandeId}>
                      {/* Étoiles de l'avis */}
                      <span className="stats-avis-etoiles">
                        {"★".repeat(a.note)}{"☆".repeat(5 - a.note)}
                      </span>{" "}
                      {/* Client et numéro de commande */}
                      <strong>{a.client}</strong> · commande n° {a.commandeId}
                      {/* Commentaire s'il existe */}
                      {a.commentaire && <div>« {a.commentaire} »</div>}
                    </li>
                  ))}
                </ul>
              </>
            )}
          </section>
        )}

        {/* Bouton de retour à l'espace administrateur */}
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

// Exporte le composant
export default Statistiques;
