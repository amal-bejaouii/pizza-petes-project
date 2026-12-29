// Fichier : AvisController.java
// Fonctionnalité bonus : le client note une commande terminée, l'administrateur voit la moyenne.
// Paquet du back-end
package com.pizzapetes.backend;

// Réponse HTTP avec code et corps
import org.springframework.http.ResponseEntity;
// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web
import org.springframework.web.bind.annotation.*;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Objet clé/valeur modifiable
import java.util.HashMap;
// Liste
import java.util.List;
// Objet JSON
import java.util.Map;

// Bonus : le client note une commande livrée ou récupérée (1 à 5 étoiles)
// Contrôleur REST
@RestController
// Autorise le site et le mobile
@CrossOrigin(
    origins = {
        // Site React
        "http://localhost:5173",
        // Mobile Flutter (web)
        "http://localhost:5174"
    },
    // Autorise les appels du site et du mobile
    allowCredentials = "true"
)
// Préfixe /api
@RequestMapping("/api")
// Début du contrôleur
public class AvisController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : appelé une fois au démarrage du serveur
    public AvisController(JdbcTemplate jdbcTemplate) {
        // On garde le JdbcTemplate
        this.jdbcTemplate = jdbcTemplate;

        // La table est créée automatiquement si elle n'existe pas encore,
        // pour que la base de chaque membre de l'équipe fonctionne sans script
        // Exécute une requête SQL sans résultat
        jdbcTemplate.execute("""
            -- Crée la table avis seulement si elle n’existe pas
            CREATE TABLE IF NOT EXISTS avis (
                -- Identifiant auto-incrémenté
                id SERIAL PRIMARY KEY,
                -- Commande notée ; UNIQUE = une seule note par commande...
                commande_id INTEGER NOT NULL UNIQUE
                    -- ... clé étrangère ; si la commande est supprimée, l’avis l’est aussi
                    REFERENCES commandes(id) ON DELETE CASCADE,
                -- Client qui a donné l’avis...
                utilisateur_id INTEGER NOT NULL
                    -- ... clé étrangère vers utilisateurs
                    REFERENCES utilisateurs(id) ON DELETE CASCADE,
                -- Note obligatoire entre 1 et 5 (contrôle CHECK)
                note INTEGER NOT NULL CHECK (note BETWEEN 1 AND 5),
                -- Commentaire facultatif
                commentaire TEXT,
                -- Date de l’avis, maintenant par défaut
                date_avis TIMESTAMP NOT NULL DEFAULT NOW()
            )
            """);
    }

    // Corps JSON reçu : { "note": 4, "commentaire": "..." }
    public record AvisRequest(Integer note, String commentaire) {}

    // Avis déjà donnés par le client connecté (pour afficher ses étoiles)
    // Route GET /api/avis/mes-avis
    @GetMapping("/avis/mes-avis")
    // Méthode qui renvoie les avis du client
    public ResponseEntity<?> mesAvis(HttpServletRequest requete) {
        // Identifiant du client lu dans le token JWT
        Integer utilisateurId = (Integer) requete.getAttribute("utilisateurId");
        // Pas connecté ou pas client...
        if (utilisateurId == null || !"CLIENT".equals(requete.getAttribute("role"))) {
            // ... erreur 401...
            return ResponseEntity.status(401)
                // ... avec un message
                .body(Map.of("message", "Veuillez vous connecter"));
        }

        // Liste des avis du client
        List<Map<String, Object>> avis = jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Colonnes renvoyées avec des noms prêts pour le JavaScript
            SELECT commande_id AS "commandeId", note, commentaire,
                   -- Date de l’avis
                   date_avis AS "date"
            -- Table des avis
            FROM avis
            -- Seulement ce client
            WHERE utilisateur_id = ?
            """,
            // Paramètre : client
            utilisateurId
        );
        // Réponse 200 avec la liste
        return ResponseEntity.ok(avis);
    }

    // Le client note une de ses commandes terminées (une seule fois)
    // Route POST /api/commandes/{id}/avis
    @PostMapping("/commandes/{id}/avis")
    // Méthode qui enregistre une note
    public ResponseEntity<?> noter(
        // Commande dans l'URL
        @PathVariable("id") Integer id,
        // Corps JSON
        @RequestBody AvisRequest request,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {
        // Identifiant du client
        Integer utilisateurId = (Integer) requete.getAttribute("utilisateurId");
        // Pas connecté ou pas client...
        if (utilisateurId == null || !"CLIENT".equals(requete.getAttribute("role"))) {
            // ... erreur 401...
            return ResponseEntity.status(401)
                // ... avec un message
                .body(Map.of("message", "Veuillez vous connecter"));
        }

        // Note absente...
        if (request == null || request.note() == null
            // ... ou hors de l'intervalle 1 à 5...
            || request.note() < 1 || request.note() > 5) {
            // ... erreur 400...
            return ResponseEntity.badRequest()
                // ... avec un message
                .body(Map.of("message", "La note doit être comprise entre 1 et 5"));
        }

        // Cherche la commande...
        List<Map<String, Object>> commandes = jdbcTemplate.queryForList(
            // ... qui doit appartenir à ce client
            "SELECT statut FROM commandes WHERE id = ? AND utilisateur_id = ?",
            // Paramètres : commande et client
            id, utilisateurId
        );
        // Pas trouvée...
        if (commandes.isEmpty()) {
            // ... erreur 404...
            return ResponseEntity.status(404)
                // ... avec un message
                .body(Map.of("message", "Commande introuvable"));
        }

        // Statut de la commande
        String statut = String.valueOf(commandes.get(0).get("statut"));
        // Pas encore livrée ni récupérée...
        if (!"Livree".equals(statut) && !"Recuperee".equals(statut)) {
            // ... erreur 400...
            return ResponseEntity.badRequest().body(Map.of(
                // ... avec un message
                "message", "Vous pourrez noter la commande une fois livrée ou récupérée"));
        }

        // Compte les avis déjà donnés...
        Integer deja = jdbcTemplate.queryForObject(
            // ... pour cette commande
            "SELECT COUNT(*) FROM avis WHERE commande_id = ?", Integer.class, id);
        // Déjà notée...
        if (deja != null && deja > 0) {
            // ... erreur 409...
            return ResponseEntity.status(409)
                // ... avec un message
                .body(Map.of("message", "Vous avez déjà noté cette commande"));
        }

        // Commentaire...
        String commentaire = request.commentaire() == null
            // ... null s'il est absent...
            ? null
            // ... sinon sans espaces autour
            : request.commentaire().trim();
        // Trop long (plus de 500 caractères)...
        if (commentaire != null && commentaire.length() > 500) {
            // ... on le coupe à 500
            commentaire = commentaire.substring(0, 500);
        }

        // Insère l'avis
        jdbcTemplate.update(
            // Début du bloc SQL
            """
            -- Table et colonnes remplies
            INSERT INTO avis (commande_id, utilisateur_id, note, commentaire)
            -- 4 paramètres
            VALUES (?, ?, ?, ?)
            """,
            // Commande, client et note
            id, utilisateurId, request.note(),
            // Commentaire (null s'il est vide)
            (commentaire == null || commentaire.isEmpty()) ? null : commentaire
        );

        // Objet JSON de la réponse
        Map<String, Object> reponse = new HashMap<>();
        // Message de remerciement
        reponse.put("message", "Merci pour votre avis !");
        // Commande notée
        reponse.put("commandeId", id);
        // Note
        reponse.put("note", request.note());
        // Commentaire
        reponse.put("commentaire", commentaire);
        // Réponse 200
        return ResponseEntity.ok(reponse);
    }

    // L'administrateur consulte la note moyenne et les derniers avis
    // Route GET /api/admin/avis
    @GetMapping("/admin/avis")
    // Méthode pour l'administrateur
    public ResponseEntity<?> avisAdmin(HttpServletRequest requete) {
        // Rôle différent de ADMIN...
        if (!"ADMIN".equals(requete.getAttribute("role"))) {
            // ... erreur 401...
            return ResponseEntity.status(401)
                // ... avec un message
                .body(Map.of("message", "Accès réservé à l'administrateur"));
        }

        // Une seule ligne de résumé
        Map<String, Object> resume = jdbcTemplate.queryForMap(
            // Début du bloc SQL
            """
            -- Nombre d’avis...
            SELECT COUNT(*) AS nombre,
                   -- ... et moyenne arrondie à 1 décimale (0 s’il n’y en a pas)
                   COALESCE(ROUND(AVG(note)::numeric, 1), 0) AS moyenne
            -- Table des avis
            FROM avis
            """
        );

        // Les derniers avis
        List<Map<String, Object>> derniers = jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Commande, note, commentaire...
            SELECT a.commande_id AS "commandeId", a.note, a.commentaire,
                   -- ... date...
                   a.date_avis AS "date",
                   -- ... et nom complet du client (|| colle les textes)
                   u.prenom || ' ' || u.nom AS client
            -- Table des avis (alias a)
            FROM avis a
            -- Jointure avec le client
            JOIN utilisateurs u ON u.id = a.utilisateur_id
            -- Les plus récents d’abord
            ORDER BY a.date_avis DESC
            -- Seulement les 10 derniers
            LIMIT 10
            """
        );

        // Objet JSON de la réponse
        Map<String, Object> reponse = new HashMap<>();
        // Nombre d'avis
        reponse.put("nombre", resume.get("nombre"));
        // Moyenne
        reponse.put("moyenne", resume.get("moyenne"));
        // Liste des derniers avis
        reponse.put("avis", derniers);
        // Réponse 200
        return ResponseEntity.ok(reponse);
    }
}
