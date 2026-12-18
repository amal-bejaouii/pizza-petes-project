package com.pizzapetes.backend;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.Map;

// US31 : statistiques de la pizzeria pour l'administrateur
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api/admin")
public class StatistiquesController {

    private final JdbcTemplate jdbcTemplate;

    public StatistiquesController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // jours = 7, 30 ou 0 (depuis le début)
    @GetMapping("/statistiques")
    public Map<String, Object> statistiques(
        @RequestParam(defaultValue = "30") int jours,
        HttpSession session
    ) {

        if (!"ADMIN".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Accès réservé aux administrateurs"
            );
        }

        if (jours != 0 && jours != 7 && jours != 30) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Période invalide"
            );
        }

        // Début de la période (très ancien si « depuis le début »)
        Timestamp debut = Timestamp.valueOf(
            (jours == 0
                ? LocalDate.of(2000, 1, 1)
                : LocalDate.now().minusDays(jours - 1)
            ).atStartOfDay()
        );

        Map<String, Object> resultat = new HashMap<>();
        resultat.put("jours", jours);

        // T58 : ventes et nombre de commandes (hors commandes annulées)
        resultat.put("resume", jdbcTemplate.queryForMap(
            """
            SELECT
                COUNT(*) FILTER (WHERE statut <> 'Annulee') AS commandes,
                COALESCE(SUM(montant_total)
                    FILTER (WHERE statut <> 'Annulee'), 0) AS ventes,
                COALESCE(AVG(montant_total)
                    FILTER (WHERE statut <> 'Annulee'), 0) AS panier_moyen,
                COUNT(*) FILTER (WHERE statut = 'Annulee') AS annulees,
                COUNT(*) FILTER (WHERE statut IN ('Livree', 'Recuperee'))
                    AS terminees,
                COUNT(*) FILTER (WHERE statut <> 'Annulee'
                    AND mode_reception = 'LIVRAISON') AS livraisons,
                COUNT(*) FILTER (WHERE statut <> 'Annulee'
                    AND mode_reception = 'RETRAIT') AS retraits
            FROM commandes
            WHERE date_commande >= ?
            """,
            debut
        ));

        // T59 : pizzas les plus commandées
        resultat.put("topPizzas", jdbcTemplate.queryForList(
            """
            SELECT p.nom,
                   SUM(dc.quantite) AS quantite,
                   SUM(dc.quantite * dc.prix_unitaire) AS ventes
            FROM details_commande dc
            JOIN commandes c ON c.id = dc.commande_id
            JOIN pizzas p ON p.id = dc.pizza_id
            WHERE c.statut <> 'Annulee'
              AND c.date_commande >= ?
            GROUP BY p.nom
            ORDER BY quantite DESC, ventes DESC
            LIMIT 5
            """,
            debut
        ));

        // Ventes par jour (les 7 ou 30 derniers jours, 30 pour « tout »)
        int joursGraphique = jours == 7 ? 7 : 30;

        resultat.put("ventesParJour", jdbcTemplate.queryForList(
            """
            SELECT TO_CHAR(j.jour, 'YYYY-MM-DD') AS jour,
                   COUNT(c.id) AS commandes,
                   COALESCE(SUM(c.montant_total), 0) AS ventes
            FROM generate_series(
                     CURRENT_DATE - (? - 1) * INTERVAL '1 day',
                     CURRENT_DATE,
                     INTERVAL '1 day'
                 ) AS j(jour)
            LEFT JOIN commandes c
                   ON c.date_commande::date = j.jour::date
                  AND c.statut <> 'Annulee'
            GROUP BY j.jour
            ORDER BY j.jour
            """,
            joursGraphique
        ));

        return resultat;
    }
}
