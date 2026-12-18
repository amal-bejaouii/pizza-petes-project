package com.pizzapetes.backend;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

// US29 : consulter et gérer les commandes
// US30 : affecter les commandes aux livreurs
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api/admin")
public class AdminCommandeController {

    private final JdbcTemplate jdbcTemplate;

    public AdminCommandeController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public record StatutRequest(String statut) {}

    public record AffectationRequest(Integer livreurId) {}

    private void verifierAdmin(HttpSession session) {
        if (!"ADMIN".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Accès réservé aux administrateurs"
            );
        }
    }

    // Statut et mode de réception d'une commande (404 si elle n'existe pas)
    private Map<String, Object> commandeExistante(Integer id) {
        List<Map<String, Object>> resultats = jdbcTemplate.queryForList(
            "SELECT statut, mode_reception FROM commandes WHERE id = ?",
            id
        );

        if (resultats.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Commande introuvable"
            );
        }

        return resultats.get(0);
    }

    private static final String SELECT_COMMANDES = """
        SELECT c.id, c.date_commande, c.montant_total, c.statut,
               c.mode_reception, c.adresse_livraison, c.livreur_id,
               c.date_livraison,
               u.nom AS client_nom, u.prenom AS client_prenom,
               u.telephone AS client_telephone,
               l.nom AS livreur_nom, l.prenom AS livreur_prenom,
               (SELECT COALESCE(SUM(dc.quantite), 0)
                FROM details_commande dc
                WHERE dc.commande_id = c.id) AS nombre_pizzas
        FROM commandes c
        JOIN utilisateurs u ON u.id = c.utilisateur_id
        LEFT JOIN utilisateurs l ON l.id = c.livreur_id
        """;

    private Map<String, Object> lireCommande(java.sql.ResultSet rs)
        throws java.sql.SQLException {

        Map<String, Object> commande = new HashMap<>();

        commande.put("id", rs.getInt("id"));
        commande.put("date", rs.getTimestamp("date_commande"));
        commande.put("total", rs.getBigDecimal("montant_total"));
        commande.put("statut", rs.getString("statut"));
        commande.put("modeReception", rs.getString("mode_reception"));
        commande.put("adresseLivraison", rs.getString("adresse_livraison"));
        commande.put("dateLivraison", rs.getTimestamp("date_livraison"));
        commande.put("nombrePizzas", rs.getInt("nombre_pizzas"));
        commande.put("client",
            rs.getString("client_prenom") + " " + rs.getString("client_nom"));
        commande.put("clientTelephone", rs.getString("client_telephone"));

        int livreurId = rs.getInt("livreur_id");
        commande.put("livreurId", rs.wasNull() ? null : livreurId);
        commande.put("livreur", rs.wasNull()
            ? null
            : rs.getString("livreur_prenom") + " " + rs.getString("livreur_nom"));

        commande.put("etapes", StatutCommande.etapes(
            rs.getString("mode_reception")));

        return commande;
    }

    // T52 : liste de toutes les commandes, les plus récentes d'abord
    @GetMapping("/commandes")
    public List<Map<String, Object>> listeCommandes(HttpSession session) {

        verifierAdmin(session);

        return jdbcTemplate.query(
            SELECT_COMMANDES + " ORDER BY c.date_commande DESC",
            (rs, rowNum) -> lireCommande(rs)
        );
    }

    // T53 : détail d'une commande
    @GetMapping("/commandes/{id}")
    public Map<String, Object> detailCommande(
        @PathVariable Integer id,
        HttpSession session
    ) {

        verifierAdmin(session);

        List<Map<String, Object>> resultats = jdbcTemplate.query(
            SELECT_COMMANDES + " WHERE c.id = ?",
            (rs, rowNum) -> lireCommande(rs),
            id
        );

        if (resultats.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Commande introuvable"
            );
        }

        Map<String, Object> commande = resultats.get(0);

        commande.put("articles", jdbcTemplate.query(
            """
            SELECT p.nom AS pizza_nom, dc.quantite, dc.prix_unitaire,
                   dc.taille, dc.pate, dc.garnitures
            FROM details_commande dc
            JOIN pizzas p ON p.id = dc.pizza_id
            WHERE dc.commande_id = ?
            ORDER BY dc.id
            """,
            (rs, rowNum) -> {
                Map<String, Object> article = new HashMap<>();
                article.put("pizzaNom", rs.getString("pizza_nom"));
                article.put("quantite", rs.getInt("quantite"));
                article.put("prixUnitaire", rs.getBigDecimal("prix_unitaire"));
                article.put("taille", rs.getString("taille"));
                article.put("pate", rs.getString("pate"));
                article.put("garnitures", rs.getString("garnitures"));
                return article;
            },
            id
        ));

        return commande;
    }

    // T54 : modifier le statut ou annuler une commande
    @PutMapping("/commandes/{id}/statut")
    public Map<String, Object> modifierStatut(
        @PathVariable Integer id,
        @RequestBody StatutRequest data,
        HttpSession session
    ) {

        verifierAdmin(session);
        Map<String, Object> commande = commandeExistante(id);

        String actuel = (String) commande.get("statut");
        String mode = (String) commande.get("mode_reception");
        String nouveau = data == null ? null : data.statut();

        if (StatutCommande.estTerminee(actuel)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cette commande est terminée : son statut ne change plus"
            );
        }

        List<String> autorises = new ArrayList<>(StatutCommande.etapes(mode));
        autorises.add(StatutCommande.ANNULEE);

        if (nouveau == null || !autorises.contains(nouveau)) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Statut invalide pour cette commande"
            );
        }

        jdbcTemplate.update(
            """
            UPDATE commandes
            SET statut = ?,
                date_livraison = CASE
                    WHEN ? IN ('Livree', 'Recuperee') THEN NOW()
                    ELSE date_livraison
                END
            WHERE id = ?
            """,
            nouveau,
            nouveau,
            id
        );

        return Map.of(
            "message", StatutCommande.ANNULEE.equals(nouveau)
                ? "Commande annulée"
                : "Statut mis à jour",
            "statut", nouveau
        );
    }

    // T56 : livreurs disponibles, avec leurs livraisons en cours
    @GetMapping("/livreurs")
    public List<Map<String, Object>> listeLivreurs(HttpSession session) {

        verifierAdmin(session);

        return jdbcTemplate.queryForList(
            """
            SELECT u.id, u.nom, u.prenom, u.telephone,
                   (SELECT COUNT(*) FROM commandes c
                    WHERE c.livreur_id = u.id
                      AND c.statut NOT IN ('Livree', 'Annulee'))
                       AS livraisons_en_cours
            FROM utilisateurs u
            WHERE UPPER(u.role) = 'LIVREUR'
            ORDER BY u.nom, u.prenom
            """
        );
    }

    // T57 : enregistrer l'affectation d'une commande à un livreur
    @PutMapping("/commandes/{id}/livreur")
    public Map<String, Object> affecterLivreur(
        @PathVariable Integer id,
        @RequestBody AffectationRequest data,
        HttpSession session
    ) {

        verifierAdmin(session);
        Map<String, Object> commande = commandeExistante(id);

        if (!"LIVRAISON".equals(commande.get("mode_reception"))) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Seules les commandes en livraison ont un livreur"
            );
        }

        if (StatutCommande.estTerminee((String) commande.get("statut"))) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cette commande est terminée : elle ne peut plus être affectée"
            );
        }

        Integer livreurId = data == null ? null : data.livreurId();

        if (livreurId != null) {
            Integer estLivreur = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*) FROM utilisateurs
                WHERE id = ? AND UPPER(role) = 'LIVREUR'
                """,
                Integer.class,
                livreurId
            );

            if (estLivreur == null || estLivreur == 0) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Ce compte n'est pas un livreur"
                );
            }
        }

        jdbcTemplate.update(
            "UPDATE commandes SET livreur_id = ? WHERE id = ?",
            livreurId,
            id
        );

        return Map.of(
            "message", livreurId == null
                ? "Affectation retirée"
                : "Commande affectée au livreur"
        );
    }
}
