// Fichier : RoleController.java
// Connexion du livreur et de l'administrateur, et vérification de leur token JWT (US19, US25).

// Paquet du back-end
package com.pizzapetes.backend;

// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web de Spring
import org.springframework.web.bind.annotation.*;
// Réponse HTTP avec code et corps
import org.springframework.http.ResponseEntity;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Liste de résultats
import java.util.List;
// Objet JSON clé/valeur
import java.util.Map;
// HashMap : Map modifiable (pour ajouter le token à la réponse)
import java.util.HashMap;

// Contrôleur REST (réponses JSON)
@RestController
// Routes préfixées par /api
@RequestMapping("/api")
// Autorise le site et le mobile à appeler l'API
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
public class RoleController {

    // Accès à la base de données
    private final JdbcTemplate jdbcTemplate;

    // Service qui crée les tokens JWT
    private final JwtService jwtService;

    // Constructeur : Spring fournit le JdbcTemplate et le JwtService
    public RoleController(JdbcTemplate jdbcTemplate, JwtService jwtService) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
        // On garde le JwtService
        this.jwtService = jwtService;
    }

    // Connexion commune Livreur / Administrateur
    // Méthode privée partagée par les deux connexions
    private ResponseEntity<?> connecter(
            // Données envoyées (telephone, password)
            Map<String, String> data,
            // Requête HTTP (non utilisée pour la connexion)
            HttpServletRequest requete,
            // Rôle exigé : LIVREUR ou ADMIN
            String roleAttendu) {

        // Téléphone saisi
        String telephone = data.get("telephone");
        // Mot de passe saisi
        String password = data.get("password");

        // Champ absent...
        if (telephone == null || password == null
                // ... ou vide
                || telephone.isBlank() || password.isBlank()) {

            // Erreur 400
            return ResponseEntity.badRequest().body(
                // Message d'erreur
                Map.of("message", "Tous les champs sont obligatoires")
            );
        }

        // Téléphone nettoyé...
        String telephoneNettoye =
            // ... garde seulement les chiffres et le +
            telephone.replaceAll("[^0-9+]", "");

        // Requête de connexion
        String sql = """
            -- Colonnes renvoyées
            SELECT id, nom, prenom, username, telephone, role
            -- Table des comptes
            FROM utilisateurs
            -- Compare le téléphone nettoyé
            WHERE regexp_replace(telephone, '[^0-9+]', '', 'g') = ?
            -- Vérifie le mot de passe crypté avec bcrypt
            AND password_hash = crypt(?, password_hash)
            -- Vérifie que le compte a bien le rôle demandé
            AND UPPER(role) = ?
            """;

        // Liste des comptes trouvés
        List<Map<String, Object>> users =
            // Exécute la requête...
            jdbcTemplate.queryForList(
                // ... avec la requête SQL
                sql,
                // 1er paramètre : téléphone
                telephoneNettoye,
                // 2e paramètre : mot de passe
                password,
                // 3e paramètre : rôle attendu
                roleAttendu
            );

        // Aucun compte trouvé...
        if (users.isEmpty()) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Corps JSON
                Map.of(
                    // Clé message
                    "message",
                    // Texte de l'erreur
                    "Identifiants incorrects ou accès non autorisé"
                )
            );
        }

        // Copie modifiable du compte trouvé
        Map<String, Object> utilisateur = new HashMap<>(users.get(0));

        // Crée le token JWT signé avec l'id du compte et le rôle (LIVREUR ou ADMIN)
        utilisateur.put("token", jwtService.creerToken(utilisateur.get("id"), roleAttendu));

        // Réponse 200 avec le compte et le token
        return ResponseEntity.ok(utilisateur);
    }

    // US19 : Connexion Livreur
    // Route POST /api/login/livreur
    @PostMapping("/login/livreur")
    // Méthode de connexion livreur
    public ResponseEntity<?> loginLivreur(
            // Corps JSON
            @RequestBody Map<String, String> data,
            // Requête HTTP (token JWT)
            HttpServletRequest requete) {

        // Appelle la méthode commune avec le rôle LIVREUR
        return connecter(data, requete, "LIVREUR");
    }

    // US25 : Connexion Administrateur
    // Route POST /api/login/admin
    @PostMapping("/login/admin")
    // Méthode de connexion administrateur
    public ResponseEntity<?> loginAdmin(
            // Corps JSON
            @RequestBody Map<String, String> data,
            // Requête HTTP (token JWT)
            HttpServletRequest requete) {

        // Appelle la méthode commune avec le rôle ADMIN
        return connecter(data, requete, "ADMIN");
    }

    // Vérifier le token du livreur
    // Route GET /api/livreur/me
    @GetMapping("/livreur/me")
    // Renvoie le livreur connecté
    public ResponseEntity<?> livreurConnecte(HttpServletRequest requete) {

        // Si le token n'est pas celui d'un livreur...
        if (!"LIVREUR".equals(requete.getAttribute("role"))) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Accès refusé")
            );
        }

        // Identifiant lu dans le token JWT
        Object id = requete.getAttribute("utilisateurId");

        // Cherche le compte dans la base
        List<Map<String, Object>> users = jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Colonnes renvoyées
            SELECT id, nom, prenom, username, telephone, role
            -- Ligne de ce compte
            FROM utilisateurs WHERE id = ?
            """,
            // Paramètre : l'identifiant
            id
        );

        // Compte supprimé entre-temps...
        if (users.isEmpty()) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Utilisateur introuvable")
            );
        }

        // Réponse 200 avec le livreur
        return ResponseEntity.ok(users.get(0));
    }

    // Vérifier le token administrateur
    // Route GET /api/admin/me
    @GetMapping("/admin/me")
    // Renvoie l'administrateur connecté
    public ResponseEntity<?> adminConnecte(HttpServletRequest requete) {

        // Si le token n'est pas celui d'un admin...
        if (!"ADMIN".equals(requete.getAttribute("role"))) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Accès refusé")
            );
        }

        // Identifiant lu dans le token JWT
        Object id = requete.getAttribute("utilisateurId");

        // Cherche le compte
        List<Map<String, Object>> users = jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Colonnes renvoyées
            SELECT id, nom, prenom, username, telephone, role
            -- Ligne de ce compte
            FROM utilisateurs WHERE id = ?
            """,
            // Paramètre : l'identifiant
            id
        );

        // Compte introuvable...
        if (users.isEmpty()) {
            // ... erreur 401
            return ResponseEntity.status(401).body(
                // Message
                Map.of("message", "Utilisateur introuvable")
            );
        }

        // Réponse 200 avec l'administrateur
        return ResponseEntity.ok(users.get(0));
    }
}
