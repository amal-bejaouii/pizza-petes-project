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

    @GetMapping("/livreur/commandes")
    public List<Map<String, Object>> commandesAttribuees(
        HttpSession session
    ) {

        // Seul un livreur connecté peut voir ses missions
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
}
