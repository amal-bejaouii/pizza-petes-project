// Fichier : ParametresController.java
// US28 : listes des garnitures et des tailles (publiques) et leur gestion par l'administrateur.
// Paquet du back-end
package com.pizzapetes.backend;

// Erreur levée si le nom existe déjà (colonne UNIQUE)
import org.springframework.dao.DuplicateKeyException;
// Codes HTTP
import org.springframework.http.HttpStatus;
// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web
import org.springframework.web.bind.annotation.*;
// Exception qui renvoie un code HTTP
import org.springframework.web.server.ResponseStatusException;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Nombre décimal exact pour les prix
import java.math.BigDecimal;
// Liste
import java.util.List;
// Objet JSON
import java.util.Map;

// Contrôleur REST
@RestController
// Autorise le site et le mobile (le token JWT est envoyé dans l'en-tête Authorization)
@CrossOrigin(origins = {"http://localhost:5173", "http://localhost:5174"}, allowCredentials = "true")
// Préfixe /api
@RequestMapping("/api")
// Début du contrôleur
public class ParametresController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public ParametresController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Corps JSON d'une garniture : nom et prix
    public record GarnitureRequest(String nom, BigDecimal prix) {}

    // Corps JSON d'une taille : nom et supplément
    public record TailleRequest(String nom, BigDecimal supplement) {}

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

    // ===================== GARNITURES (T51) =====================

    // Validation d'une garniture
    private void verifierGarniture(GarnitureRequest data) {
        // Nom absent ou vide...
        if (data.nom() == null || data.nom().isBlank()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST, "Le nom est obligatoire");
        }
        // Prix absent ou négatif (0 est accepté)...
        if (data.prix() == null || data.prix().compareTo(BigDecimal.ZERO) < 0) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST, "Le prix ne peut pas être négatif");
        }
    }

    // Lit une garniture par son id
    private Map<String, Object> lireGarniture(Integer id) {
        // Exécute la requête...
        List<Map<String, Object>> liste = jdbcTemplate.queryForList(
            // ... qui cherche la garniture
            "SELECT id, nom, prix FROM garnitures WHERE id = ?", id);

        // Rien trouvé...
        if (liste.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND, "Garniture introuvable");
        }
        // Renvoie la garniture
        return liste.get(0);
    }

    // Route GET /api/garnitures (publique : utilisée par la personnalisation)
    @GetMapping("/garnitures")
    // Méthode qui renvoie la liste
    public List<Map<String, Object>> garnitures() {
        // Exécute et renvoie...
        return jdbcTemplate.queryForList(
            // ... toutes les garnitures triées par id
            "SELECT id, nom, prix FROM garnitures ORDER BY id");
    }

    // Route POST /api/admin/garnitures
    @PostMapping("/admin/garnitures")
    // Méthode d'ajout
    public Map<String, Object> ajouterGarniture(
        // Corps JSON et requête (token JWT)
        @RequestBody GarnitureRequest data, HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie le nom et le prix
        verifierGarniture(data);

        // Essaie d'insérer
        try {
            // Insère et récupère le nouvel id...
            Integer id = jdbcTemplate.queryForObject(
                // ... avec cette requête
                "INSERT INTO garnitures (nom, prix) VALUES (?, ?) RETURNING id",
                // Type du résultat, nom et prix
                Integer.class, data.nom().trim(), data.prix());
            // Renvoie la garniture créée
            return lireGarniture(id);
        // Nom déjà utilisé...
        } catch (DuplicateKeyException e) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT, "Cette garniture existe déjà");
        }
    }

    // Route PUT /api/admin/garnitures/{id}
    @PutMapping("/admin/garnitures/{id}")
    // Méthode de modification
    public Map<String, Object> modifierGarniture(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Corps JSON et requête (token JWT)
        @RequestBody GarnitureRequest data, HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que la garniture existe (sinon 404)
        lireGarniture(id);
        // Vérifie les nouvelles valeurs
        verifierGarniture(data);

        // Essaie de modifier
        try {
            // Exécute la mise à jour...
            jdbcTemplate.update(
                // ... avec cette requête
                "UPDATE garnitures SET nom = ?, prix = ? WHERE id = ?",
                // Nom, prix et identifiant
                data.nom().trim(), data.prix(), id);
        // Nom déjà utilisé par une autre garniture...
        } catch (DuplicateKeyException e) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT, "Cette garniture existe déjà");
        }
        // Renvoie la garniture modifiée
        return lireGarniture(id);
    }

    // Route DELETE /api/admin/garnitures/{id}
    @DeleteMapping("/admin/garnitures/{id}")
    // Méthode de suppression
    public Map<String, String> supprimerGarniture(
        // Identifiant et requête (token JWT)
        @PathVariable Integer id, HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que la garniture existe
        lireGarniture(id);
        // Supprime la garniture
        jdbcTemplate.update("DELETE FROM garnitures WHERE id = ?", id);
        // Réponse JSON de succès
        return Map.of("message", "Garniture supprimée");
    }

    // ======================= TAILLES (T50) =======================

    // Le supplément peut être négatif (Petite = -2)
    // Validation d'une taille
    private void verifierTaille(TailleRequest data) {
        // Nom absent ou vide...
        if (data.nom() == null || data.nom().isBlank()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST, "Le nom est obligatoire");
        }
        // Supplément absent...
        if (data.supplement() == null) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST, "Le supplément est obligatoire");
        }
    }

    // Lit une taille par son id
    private Map<String, Object> lireTaille(Integer id) {
        // Exécute la requête...
        List<Map<String, Object>> liste = jdbcTemplate.queryForList(
            // ... qui cherche la taille
            "SELECT id, nom, supplement FROM tailles WHERE id = ?", id);

        // Rien trouvé...
        if (liste.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND, "Taille introuvable");
        }
        // Renvoie la taille
        return liste.get(0);
    }

    // Route GET /api/tailles (publique)
    @GetMapping("/tailles")
    // Méthode qui renvoie la liste
    public List<Map<String, Object>> tailles() {
        // Exécute et renvoie...
        return jdbcTemplate.queryForList(
            // ... toutes les tailles triées par id
            "SELECT id, nom, supplement FROM tailles ORDER BY id");
    }

    // Route POST /api/admin/tailles
    @PostMapping("/admin/tailles")
    // Méthode d'ajout
    public Map<String, Object> ajouterTaille(
        // Corps JSON et requête (token JWT)
        @RequestBody TailleRequest data, HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie le nom et le supplément
        verifierTaille(data);

        // Essaie d'insérer
        try {
            // Insère et récupère le nouvel id...
            Integer id = jdbcTemplate.queryForObject(
                // ... avec cette requête
                "INSERT INTO tailles (nom, supplement) VALUES (?, ?) RETURNING id",
                // Type du résultat, nom et supplément
                Integer.class, data.nom().trim(), data.supplement());
            // Renvoie la taille créée
            return lireTaille(id);
        // Nom déjà utilisé...
        } catch (DuplicateKeyException e) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT, "Cette taille existe déjà");
        }
    }

    // Route PUT /api/admin/tailles/{id}
    @PutMapping("/admin/tailles/{id}")
    // Méthode de modification
    public Map<String, Object> modifierTaille(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Corps JSON et requête (token JWT)
        @RequestBody TailleRequest data, HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que la taille existe
        lireTaille(id);
        // Vérifie les nouvelles valeurs
        verifierTaille(data);

        // Essaie de modifier
        try {
            // Exécute la mise à jour...
            jdbcTemplate.update(
                // ... avec cette requête
                "UPDATE tailles SET nom = ?, supplement = ? WHERE id = ?",
                // Nom, supplément et identifiant
                data.nom().trim(), data.supplement(), id);
        // Nom déjà utilisé...
        } catch (DuplicateKeyException e) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT, "Cette taille existe déjà");
        }
        // Renvoie la taille modifiée
        return lireTaille(id);
    }

    // Route DELETE /api/admin/tailles/{id}
    @DeleteMapping("/admin/tailles/{id}")
    // Méthode de suppression
    public Map<String, String> supprimerTaille(
        // Identifiant et requête (token JWT)
        @PathVariable Integer id, HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que la taille existe
        lireTaille(id);
        // Supprime la taille
        jdbcTemplate.update("DELETE FROM tailles WHERE id = ?", id);
        // Réponse JSON de succès
        return Map.of("message", "Taille supprimée");
    }

}