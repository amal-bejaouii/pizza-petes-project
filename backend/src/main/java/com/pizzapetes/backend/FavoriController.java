// Fichier : FavoriController.java
// US15 : le client ajoute, consulte et retire ses pizzas favorites.

// Paquet du back-end
package com.pizzapetes.backend;

// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web
import org.springframework.web.bind.annotation.*;
// Réponse HTTP avec code et corps
import org.springframework.http.ResponseEntity;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Liste
import java.util.List;
// Objet JSON
import java.util.Map;

// Contrôleur REST
@RestController
// Toutes les routes commencent par /api/favoris
@RequestMapping("/api/favoris")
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
// Début du contrôleur
public class FavoriController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public FavoriController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Ajouter une pizza aux favoris
    // Route POST /api/favoris/{pizzaId}
    @PostMapping("/{pizzaId}")
    // Méthode d'ajout
    public ResponseEntity<?> ajouterFavori(
            // Pizza indiquée dans l'URL
            @PathVariable Integer pizzaId,
            // Requête du client (token JWT)
            HttpServletRequest requete) {

        // Identifiant du client...
        Integer utilisateurId =
            // ... lu dans le token JWT
            (Integer) requete.getAttribute("utilisateurId");

        // Pas connecté...
        if (utilisateurId == null) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Veuillez vous connecter")
            );
        }

        // Vérifier si la pizza existe
        // Compte les pizzas avec cet id
        Integer existe = jdbcTemplate.queryForObject(
            // Requête SQL
            "SELECT COUNT(*) FROM pizzas WHERE id = ?",
            // Type du résultat
            Integer.class,
            // Paramètre : pizza
            pizzaId
        );

        // Pizza inexistante...
        if (existe == null || existe == 0) {
            // ... erreur 404
            return ResponseEntity.notFound().build();
        }

        // Ajouter le favori sans créer de doublon
        // Exécute l'insertion
        jdbcTemplate.update(
            // Début du bloc SQL
            """
            -- Table des favoris
            INSERT INTO favoris (utilisateur_id, pizza_id)
            -- Valeurs : client et pizza
            VALUES (?, ?)
            -- Si ce favori existe déjà, on ne fait rien (contrainte UNIQUE)
            ON CONFLICT (utilisateur_id, pizza_id) DO NOTHING
            """,
            // Paramètre : client
            utilisateurId,
            // Paramètre : pizza
            pizzaId
        );

        // Réponse 200
        return ResponseEntity.ok(
            // Message de succès
            Map.of("message", "Pizza ajoutée aux favoris")
        );
    }

    // Afficher les favoris du client connecté
    // Route GET /api/favoris
    @GetMapping
    // Méthode qui renvoie les favoris
    public ResponseEntity<?> afficherFavoris(HttpServletRequest requete) {

        // Identifiant du client...
        Integer utilisateurId =
            // ... lu dans le token JWT
            (Integer) requete.getAttribute("utilisateurId");

        // Pas connecté...
        if (utilisateurId == null) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Veuillez vous connecter")
            );
        }

        // Liste des favoris...
        List<Map<String, Object>> favoris =
            // ... résultat de la requête
            jdbcTemplate.queryForList(
                // Début du bloc SQL
                """
                -- Informations de la pizza
                SELECT p.id, p.nom, p.description, p.prix
                -- Table des favoris (alias f)
                FROM favoris f
                -- Jointure avec la pizza
                JOIN pizzas p ON p.id = f.pizza_id
                -- Seulement ce client
                WHERE f.utilisateur_id = ?
                -- Les derniers ajoutés d’abord
                ORDER BY f.id DESC
                """,
                // Paramètre : client
                utilisateurId
            );

        // Réponse 200 avec la liste
        return ResponseEntity.ok(favoris);
    }

    // Supprimer une pizza des favoris
    // Route DELETE /api/favoris/{pizzaId}
    @DeleteMapping("/{pizzaId}")
    // Méthode de suppression
    public ResponseEntity<?> supprimerFavori(
            // Pizza dans l'URL
            @PathVariable Integer pizzaId,
            // Requête HTTP (token JWT)
            HttpServletRequest requete) {

        // Identifiant du client...
        Integer utilisateurId =
            // ... lu dans le token JWT
            (Integer) requete.getAttribute("utilisateurId");

        // Pas connecté...
        if (utilisateurId == null) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Veuillez vous connecter")
            );
        }

        // Supprime et récupère le nombre de lignes supprimées
        int lignesSupprimees = jdbcTemplate.update(
            // Début du bloc SQL
            """
            -- Table des favoris
            DELETE FROM favoris
            -- Ce client et cette pizza
            WHERE utilisateur_id = ? AND pizza_id = ?
            """,
            // Paramètre : client
            utilisateurId,
            // Paramètre : pizza
            pizzaId
        );

        // Rien supprimé : ce favori n'existait pas...
        if (lignesSupprimees == 0) {
            // ... erreur 404
            return ResponseEntity.notFound().build();
        }

        // Réponse 200
        return ResponseEntity.ok(
            // Message de succès
            Map.of("message", "Pizza retirée des favoris")
        );
    }
}

