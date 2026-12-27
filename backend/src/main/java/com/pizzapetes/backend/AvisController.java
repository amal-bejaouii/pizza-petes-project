package com.pizzapetes.backend;

import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import jakarta.servlet.http.HttpSession;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

// Bonus : le client note une commande livrée ou récupérée (1 à 5 étoiles)
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api")
public class AvisController {

    private final JdbcTemplate jdbcTemplate;

    public AvisController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;

        // La table est créée automatiquement si elle n'existe pas encore,
        // pour que la base de chaque membre de l'équipe fonctionne sans script
        jdbcTemplate.execute("""
            CREATE TABLE IF NOT EXISTS avis (
                id SERIAL PRIMARY KEY,
                commande_id INTEGER NOT NULL UNIQUE
                    REFERENCES commandes(id) ON DELETE CASCADE,
                utilisateur_id INTEGER NOT NULL
                    REFERENCES utilisateurs(id) ON DELETE CASCADE,
                note INTEGER NOT NULL CHECK (note BETWEEN 1 AND 5),
                commentaire TEXT,
                date_avis TIMESTAMP NOT NULL DEFAULT NOW()
            )
            """);
    }

    public record AvisRequest(Integer note, String commentaire) {}

    // Avis déjà donnés par le client connecté (pour afficher ses étoiles)
    @GetMapping("/avis/mes-avis")
    public ResponseEntity<?> mesAvis(HttpSession session) {
        Integer utilisateurId = (Integer) session.getAttribute("utilisateurId");
        if (utilisateurId == null || !"CLIENT".equals(session.getAttribute("role"))) {
            return ResponseEntity.status(401)
                .body(Map.of("message", "Veuillez vous connecter"));
        }

        List<Map<String, Object>> avis = jdbcTemplate.queryForList(
            """
            SELECT commande_id AS "commandeId", note, commentaire,
                   date_avis AS "date"
            FROM avis
            WHERE utilisateur_id = ?
            """,
            utilisateurId
        );
        return ResponseEntity.ok(avis);
    }

    // Le client note une de ses commandes terminées (une seule fois)
    @PostMapping("/commandes/{id}/avis")
    public ResponseEntity<?> noter(
        @PathVariable("id") Integer id,
        @RequestBody AvisRequest request,
        HttpSession session
    ) {
        Integer utilisateurId = (Integer) session.getAttribute("utilisateurId");
        if (utilisateurId == null || !"CLIENT".equals(session.getAttribute("role"))) {
            return ResponseEntity.status(401)
                .body(Map.of("message", "Veuillez vous connecter"));
        }

        if (request == null || request.note() == null
            || request.note() < 1 || request.note() > 5) {
            return ResponseEntity.badRequest()
                .body(Map.of("message", "La note doit être comprise entre 1 et 5"));
        }

        List<Map<String, Object>> commandes = jdbcTemplate.queryForList(
            "SELECT statut FROM commandes WHERE id = ? AND utilisateur_id = ?",
            id, utilisateurId
        );
        if (commandes.isEmpty()) {
            return ResponseEntity.status(404)
                .body(Map.of("message", "Commande introuvable"));
        }

        String statut = String.valueOf(commandes.get(0).get("statut"));
        if (!"Livree".equals(statut) && !"Recuperee".equals(statut)) {
            return ResponseEntity.badRequest().body(Map.of(
                "message", "Vous pourrez noter la commande une fois livrée ou récupérée"));
        }

        Integer deja = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM avis WHERE commande_id = ?", Integer.class, id);
        if (deja != null && deja > 0) {
            return ResponseEntity.status(409)
                .body(Map.of("message", "Vous avez déjà noté cette commande"));
        }

        String commentaire = request.commentaire() == null
            ? null
            : request.commentaire().trim();
        if (commentaire != null && commentaire.length() > 500) {
            commentaire = commentaire.substring(0, 500);
        }

        jdbcTemplate.update(
            """
            INSERT INTO avis (commande_id, utilisateur_id, note, commentaire)
            VALUES (?, ?, ?, ?)
            """,
            id, utilisateurId, request.note(),
            (commentaire == null || commentaire.isEmpty()) ? null : commentaire
        );

        Map<String, Object> reponse = new HashMap<>();
        reponse.put("message", "Merci pour votre avis !");
        reponse.put("commandeId", id);
        reponse.put("note", request.note());
        reponse.put("commentaire", commentaire);
        return ResponseEntity.ok(reponse);
    }

    // L'administrateur consulte la note moyenne et les derniers avis
    @GetMapping("/admin/avis")
    public ResponseEntity<?> avisAdmin(HttpSession session) {
        if (!"ADMIN".equals(session.getAttribute("role"))) {
            return ResponseEntity.status(401)
                .body(Map.of("message", "Accès réservé à l'administrateur"));
        }

        Map<String, Object> resume = jdbcTemplate.queryForMap(
            """
            SELECT COUNT(*) AS nombre,
                   COALESCE(ROUND(AVG(note)::numeric, 1), 0) AS moyenne
            FROM avis
            """
        );

        List<Map<String, Object>> derniers = jdbcTemplate.queryForList(
            """
            SELECT a.commande_id AS "commandeId", a.note, a.commentaire,
                   a.date_avis AS "date",
                   u.prenom || ' ' || u.nom AS client
            FROM avis a
            JOIN utilisateurs u ON u.id = a.utilisateur_id
            ORDER BY a.date_avis DESC
            LIMIT 10
            """
        );

        Map<String, Object> reponse = new HashMap<>();
        reponse.put("nombre", resume.get("nombre"));
        reponse.put("moyenne", resume.get("moyenne"));
        reponse.put("avis", derniers);
        return ResponseEntity.ok(reponse);
    }
}
