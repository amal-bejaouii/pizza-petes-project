
package com.pizzapetes.backend;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import jakarta.servlet.http.HttpSession;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/favoris")
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
public class FavoriController {

    private final JdbcTemplate jdbcTemplate;

    public FavoriController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // Ajouter une pizza aux favoris
    @PostMapping("/{pizzaId}")
    public ResponseEntity<?> ajouterFavori(
            @PathVariable Integer pizzaId,
            HttpSession session) {

        Integer utilisateurId =
            (Integer) session.getAttribute("utilisateurId");

        if (utilisateurId == null) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Veuillez vous connecter")
            );
        }

        // Vérifier si la pizza existe
        Integer existe = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM pizzas WHERE id = ?",
            Integer.class,
            pizzaId
        );

        if (existe == null || existe == 0) {
            return ResponseEntity.notFound().build();
        }

        // Ajouter le favori sans créer de doublon
        jdbcTemplate.update(
            """
            INSERT INTO favoris (utilisateur_id, pizza_id)
            VALUES (?, ?)
            ON CONFLICT (utilisateur_id, pizza_id) DO NOTHING
            """,
            utilisateurId,
            pizzaId
        );

        return ResponseEntity.ok(
            Map.of("message", "Pizza ajoutée aux favoris")
        );
    }

    // Afficher les favoris du client connecté
    @GetMapping
    public ResponseEntity<?> afficherFavoris(HttpSession session) {

        Integer utilisateurId =
            (Integer) session.getAttribute("utilisateurId");

        if (utilisateurId == null) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Veuillez vous connecter")
            );
        }

        List<Map<String, Object>> favoris =
            jdbcTemplate.queryForList(
                """
                SELECT p.id, p.nom, p.description, p.prix
                FROM favoris f
                JOIN pizzas p ON p.id = f.pizza_id
                WHERE f.utilisateur_id = ?
                ORDER BY f.id DESC
                """,
                utilisateurId
            );

        return ResponseEntity.ok(favoris);
    }

    // Supprimer une pizza des favoris
    @DeleteMapping("/{pizzaId}")
    public ResponseEntity<?> supprimerFavori(
            @PathVariable Integer pizzaId,
            HttpSession session) {

        Integer utilisateurId =
            (Integer) session.getAttribute("utilisateurId");

        if (utilisateurId == null) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Veuillez vous connecter")
            );
        }

        int lignesSupprimees = jdbcTemplate.update(
            """
            DELETE FROM favoris
            WHERE utilisateur_id = ? AND pizza_id = ?
            """,
            utilisateurId,
            pizzaId
        );

        if (lignesSupprimees == 0) {
            return ResponseEntity.notFound().build();
        }

        return ResponseEntity.ok(
            Map.of("message", "Pizza retirée des favoris")
        );
    }
}

