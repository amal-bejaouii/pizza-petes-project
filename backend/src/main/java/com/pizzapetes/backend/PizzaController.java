// Fichier : PizzaController.java
// Menu des pizzas : liste publique (US02) et gestion par l'administrateur (US27).
// Paquet du back-end
package com.pizzapetes.backend;

// Codes HTTP
import org.springframework.http.HttpStatus;
// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Transaction
import org.springframework.transaction.annotation.Transactional;
// Annotations web
import org.springframework.web.bind.annotation.*;
// Exception qui renvoie un code HTTP
import org.springframework.web.server.ResponseStatusException;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Nombre décimal exact pour le prix
import java.math.BigDecimal;
// Liste
import java.util.List;
// Objet JSON
import java.util.Map;

// Contrôleur REST
@RestController
// Autorise le site (5173) et le mobile (5174) (le token JWT est envoyé dans l'en-tête Authorization)
@CrossOrigin(origins = {"http://localhost:5173", "http://localhost:5174"}, allowCredentials = "true")
// Préfixe /api
@RequestMapping("/api")
// Début du contrôleur
public class PizzaController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public PizzaController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Les données envoyées par le frontend
    // Corps JSON d'une pizza
    public record PizzaRequest(
        // Nom
        String nom,
        // Description
        String description,
        // Prix
        BigDecimal prix
    ) {}

    // Seul l'admin connecté peut modifier les pizzas
    // Méthode de contrôle du rôle
    private void verifierAdmin(HttpServletRequest requete) {
        // Rôle différent de ADMIN...
        if (!"ADMIN".equals(requete.getAttribute("role"))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 401 avec un message
                HttpStatus.UNAUTHORIZED, "Accès réservé aux administrateurs");
        }
    }

    // Le nom est obligatoire et le prix doit être supérieur à 0
    // Méthode de validation des données
    private void verifier(PizzaRequest data) {
        // Nom absent ou vide...
        if (data.nom() == null || data.nom().isBlank()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400 avec un message
                HttpStatus.BAD_REQUEST, "Le nom est obligatoire");
        }
        // Prix absent, nul ou négatif...
        if (data.prix() == null || data.prix().compareTo(BigDecimal.ZERO) <= 0) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400 avec un message
                HttpStatus.BAD_REQUEST, "Le prix doit être supérieur à 0");
        }
    }

    // Lire une pizza par son id (404 si elle n'existe pas)
    // Méthode qui lit une pizza
    private Map<String, Object> lirePizza(Integer id) {
        // Exécute la requête...
        List<Map<String, Object>> pizzas = jdbcTemplate.queryForList(
            // ... qui cherche la pizza par son id
            "SELECT id, nom, description, prix FROM pizzas WHERE id = ?", id);

        // Rien trouvé...
        if (pizzas.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404 avec un message
                HttpStatus.NOT_FOUND, "Pizza introuvable");
        }
        // Renvoie la pizza
        return pizzas.get(0);
    }

    // La liste des pizzas (le menu et la page admin l'utilisent)
    // Route GET /api/pizzas (publique, sans connexion)
    @GetMapping("/pizzas")
    // Méthode qui renvoie le menu
    public List<Map<String, Object>> liste() {
        // Exécute la requête et renvoie la liste...
        return jdbcTemplate.queryForList(
            // ... de toutes les pizzas triées par id
            "SELECT id, nom, description, prix FROM pizzas ORDER BY id");
    }

    // T46 : ajouter une pizza
    // Route POST /api/admin/pizzas
    @PostMapping("/admin/pizzas")
    // Méthode d'ajout
    public Map<String, Object> ajouter(
        // Corps JSON
        @RequestBody PizzaRequest data,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {
        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie le nom et le prix
        verifier(data);

        // Insère et récupère le nouvel id
        Integer id = jdbcTemplate.queryForObject(
            // Requête d'insertion ; RETURNING id renvoie l'identifiant créé
            "INSERT INTO pizzas (nom, description, prix) VALUES (?, ?, ?) RETURNING id",
            // Type du résultat
            Integer.class,
            // Nom sans espaces autour
            data.nom().trim(),
            // Description (vide si absente)
            data.description() == null ? "" : data.description().trim(),
            // Prix
            data.prix()
        );

        // Renvoie la pizza créée
        return lirePizza(id);
    }

    // T47 : modifier une pizza
    // Route PUT /api/admin/pizzas/{id}
    @PutMapping("/admin/pizzas/{id}")
    // Méthode de modification
    public Map<String, Object> modifier(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Corps JSON
        @RequestBody PizzaRequest data,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {
        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que la pizza existe (sinon 404)
        lirePizza(id);
        // Vérifie le nom et le prix
        verifier(data);

        // Exécute la mise à jour
        jdbcTemplate.update(
            // Requête SQL
            "UPDATE pizzas SET nom = ?, description = ?, prix = ? WHERE id = ?",
            // Nom
            data.nom().trim(),
            // Description
            data.description() == null ? "" : data.description().trim(),
            // Prix
            data.prix(),
            // Identifiant
            id
        );

        // Renvoie la pizza modifiée
        return lirePizza(id);
    }

    // T48 : supprimer une pizza
    // Route DELETE /api/admin/pizzas/{id}
    @DeleteMapping("/admin/pizzas/{id}")
    // Les deux suppressions forment une seule transaction
    @Transactional
    // Méthode de suppression
    public Map<String, String> supprimer(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {
        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que la pizza existe
        lirePizza(id);

        // Une pizza déjà commandée reste dans l'historique des clients
        // Compte les commandes qui contiennent cette pizza
        Integer commandes = jdbcTemplate.queryForObject(
            // Requête SQL
            "SELECT COUNT(*) FROM details_commande WHERE pizza_id = ?",
            // Type du résultat et paramètre
            Integer.class, id);

        // Déjà commandée...
        if (commandes != null && commandes > 0) {
            // ... erreur 409...
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                // ... avec un message
                "Suppression impossible : cette pizza figure dans des commandes");
        }

        // Retire d'abord la pizza des favoris
        jdbcTemplate.update("DELETE FROM favoris WHERE pizza_id = ?", id);
        // Puis supprime la pizza
        jdbcTemplate.update("DELETE FROM pizzas WHERE id = ?", id);

        // Réponse JSON de succès
        return Map.of("message", "Pizza supprimée");
    }
}