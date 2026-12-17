package com.pizzapetes.backend;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

// US20 (T29) : commandes attribuées au livreur connecté
// US21 : détail d'une livraison (client et adresse)
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api")
public class LivreurController {

    private final JdbcTemplate jdbcTemplate;

    public LivreurController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // Seul un livreur connecté peut accéder à ses missions
    private Integer livreurConnecte(HttpSession session) {

        if (!"LIVREUR".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Accès réservé aux livreurs"
            );
        }

        Integer livreurId =
            (Integer) session.getAttribute("utilisateurId");

        if (livreurId == null) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Veuillez vous connecter"
            );
        }

        return livreurId;
    }

    @GetMapping("/livreur/commandes")
    public List<Map<String, Object>> commandesAttribuees(
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        // Les livraisons à faire d'abord, puis les plus récentes
        return jdbcTemplate.query(
            """
            SELECT c.id, c.date_commande, c.montant_total, c.statut,
                   COALESCE(SUM(dc.quantite), 0) AS nombre_pizzas
            FROM commandes c
            LEFT JOIN details_commande dc ON dc.commande_id = c.id
            WHERE c.livreur_id = ?
              AND c.mode_reception = 'LIVRAISON'
            GROUP BY c.id, c.date_commande, c.montant_total, c.statut
            ORDER BY (c.statut = ?) ASC, c.date_commande DESC
            """,
            (rs, rowNum) -> {
                Map<String, Object> commande = new HashMap<>();

                commande.put("id", rs.getInt("id"));
                commande.put("date", rs.getTimestamp("date_commande"));
                commande.put("total", rs.getBigDecimal("montant_total"));
                commande.put("statut", rs.getString("statut"));
                commande.put("nombrePizzas", rs.getInt("nombre_pizzas"));

                return commande;
            },
            livreurId,
            StatutCommande.LIVREE
        );
    }

    // US21 (T31 à T33) : informations du client et adresse de livraison
    @GetMapping("/livreur/commandes/{id}")
    public Map<String, Object> detailLivraison(
        @PathVariable Integer id,
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        // La commande doit être une livraison attribuée à ce livreur
        List<Map<String, Object>> resultats = jdbcTemplate.query(
            """
            SELECT c.id, c.date_commande, c.montant_total, c.statut,
                   c.adresse_livraison,
                   u.nom, u.prenom, u.telephone
            FROM commandes c
            JOIN utilisateurs u ON u.id = c.utilisateur_id
            WHERE c.id = ?
              AND c.livreur_id = ?
              AND c.mode_reception = 'LIVRAISON'
            """,
            (rs, rowNum) -> {
                Map<String, Object> commande = new HashMap<>();

                commande.put("id", rs.getInt("id"));
                commande.put("date", rs.getTimestamp("date_commande"));
                commande.put("total", rs.getBigDecimal("montant_total"));
                commande.put("statut", rs.getString("statut"));
                commande.put("adresseLivraison",
                    rs.getString("adresse_livraison"));

                // T32 : nom et téléphone du client
                Map<String, Object> client = new HashMap<>();
                client.put("nom", rs.getString("nom"));
                client.put("prenom", rs.getString("prenom"));
                client.put("telephone", rs.getString("telephone"));
                commande.put("client", client);

                return commande;
            },
            id,
            livreurId
        );

        if (resultats.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Livraison introuvable"
            );
        }

        Map<String, Object> commande = resultats.get(0);

        // Les pizzas à livrer
        List<Map<String, Object>> articles = jdbcTemplate.query(
            """
            SELECT p.nom AS pizza_nom, dc.quantite, dc.taille, dc.pate
            FROM details_commande dc
            JOIN pizzas p ON p.id = dc.pizza_id
            WHERE dc.commande_id = ?
            ORDER BY dc.id
            """,
            (rs, rowNum) -> {
                Map<String, Object> article = new HashMap<>();

                article.put("pizzaNom", rs.getString("pizza_nom"));
                article.put("quantite", rs.getInt("quantite"));
                article.put("taille", rs.getString("taille"));
                article.put("pate", rs.getString("pate"));

                return article;
            },
            id
        );

        commande.put("articles", articles);

        return commande;
    }
}
