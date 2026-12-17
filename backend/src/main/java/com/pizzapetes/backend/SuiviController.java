package com.pizzapetes.backend;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

// US17 (T22) : suivi des commandes du client connecté
// US23 (T39) : avec l'état de livraison donné par le livreur
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api")
public class SuiviController {

    private final JdbcTemplate jdbcTemplate;

    public SuiviController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @GetMapping("/commandes/suivi")
    public List<Map<String, Object>> suivi(HttpSession session) {

        Integer utilisateurId =
            (Integer) session.getAttribute("utilisateurId");

        if (utilisateurId == null) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Veuillez vous connecter"
            );
        }

        // Seules les commandes du client connecté sont renvoyées
        return jdbcTemplate.query(
            """
            SELECT id, date_commande, montant_total, statut, mode_reception,
                   etat_livraison, date_etat_livraison, date_livraison
            FROM commandes
            WHERE utilisateur_id = ?
            ORDER BY date_commande DESC
            """,
            (rs, rowNum) -> {
                String mode = rs.getString("mode_reception");
                String statut = rs.getString("statut");

                Map<String, Object> commande = new HashMap<>();
                commande.put("id", rs.getInt("id"));
                commande.put("date", rs.getTimestamp("date_commande"));
                commande.put("total", rs.getBigDecimal("montant_total"));
                commande.put("statut", statut);
                commande.put("modeReception", mode);
                commande.put("etapes", StatutCommande.etapes(mode));

                // US23 (T39) : dernier état donné par le livreur
                commande.put("etatLivraison", rs.getString("etat_livraison"));
                commande.put("dateEtatLivraison",
                    rs.getTimestamp("date_etat_livraison"));

                // US24 (T42) : date de remise au client
                commande.put("dateLivraison",
                    rs.getTimestamp("date_livraison"));

                return commande;
            },
            utilisateurId
        );
    }
}
