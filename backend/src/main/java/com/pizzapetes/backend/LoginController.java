// Fichier : LoginController.java
// Connexion du client, déconnexion, inscription et modification du profil (US04, US05, US06, US07).
// Paquet du back-end
package com.pizzapetes.backend;

// JdbcTemplate : outil de Spring pour exécuter des requêtes SQL sur PostgreSQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web (RestController, PostMapping, RequestBody...)
import org.springframework.web.bind.annotation.*;
// ResponseEntity : réponse HTTP avec un code (200, 400, 401...) et un corps JSON
import org.springframework.http.ResponseEntity;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;
// Map : objet clé/valeur, converti en JSON
import java.util.Map;
// HashMap : Map modifiable (pour ajouter le token à la réponse)
import java.util.HashMap;
// List : liste de résultats SQL
import java.util.List;

// Contrôleur REST : chaque méthode renvoie du JSON
@RestController
// Autorise les appels depuis le site et le mobile
@CrossOrigin(
    origins = {
        // Site React
        "http://localhost:5173",
        // Mobile Flutter (web)
        "http://localhost:5174"
    },
    allowCredentials = "true"   // autorise credentials: "include" côté site
)
// Préfixe commun des routes : /api
@RequestMapping("/api")
// Début du contrôleur
public class LoginController {

    // Objet utilisé pour parler à la base de données
    private final JdbcTemplate jdbcTemplate;

    // Service qui crée les tokens JWT
    private final JwtService jwtService;

    // Constructeur : Spring injecte automatiquement le JdbcTemplate et le JwtService
    public LoginController(JdbcTemplate jdbcTemplate, JwtService jwtService) {
        // On garde le JdbcTemplate dans l'attribut de la classe
        this.jdbcTemplate = jdbcTemplate;
        // On garde le JwtService
        this.jwtService = jwtService;
    }

    // Route POST /api/login : connexion d'un client
    @PostMapping("/login")
    // Méthode de connexion ; ResponseEntity<?> = réponse de type quelconque
    public ResponseEntity<?> login(
            // Corps JSON envoyé par React, lu comme une Map (telephone, password)
            @RequestBody Map<String, String> data,
            // Requête HTTP (non utilisée pour la connexion)
            HttpServletRequest requete) {

        // Récupère le téléphone saisi
        String telephone = data.get("telephone");
        // Récupère le mot de passe saisi
        String password = data.get("password");

        // Si un champ manque...
        if (telephone == null || password == null) {
            // ... on renvoie une erreur 400 (requête invalide)
            return ResponseEntity.badRequest().body(
                // Message affiché par le site
                Map.of("message", "Champs obligatoires")
            );
        }

        // On garde seulement les chiffres et le "+" (enleve espaces, tirets...)
        // Supprime tout ce qui n'est pas chiffre ou +
        String telephoneNettoye = telephone.replaceAll("[^0-9+]", "");

        // Un numéro doit avoir au moins 8 caractères
        if (telephoneNettoye.length() < 8) {
            // Sinon erreur 400
            return ResponseEntity.badRequest().body(
                // Message d'erreur
                Map.of("message", "Numero de telephone invalide")
            );
        }

        // Meme nettoyage cote base de donnees pour comparer correctement
        // Requête SQL écrite dans un bloc de texte Java (""")
        String sql = """
            -- Colonnes renvoyées au site
            SELECT id, nom, prenom, username, telephone,
                   -- Rôle en majuscules ; CLIENT par défaut s’il est vide
                   UPPER(COALESCE(role, 'CLIENT')) AS role
            -- Table des comptes
            FROM utilisateurs
            -- Compare le téléphone de la base, nettoyé de la même façon ;  = paramètre
            WHERE regexp_replace(telephone, '[^0-9+]', '', 'g') = ?
            -- Vérifie le mot de passe : crypt() recalcule le hash bcrypt et le compare
            AND password_hash = crypt(?, password_hash)
            """;

        // Résultat : une liste de lignes (0 ou 1 utilisateur)
        List<Map<String, Object>> users =
            // Exécute la requête avec le téléphone et le mot de passe à la place des ?
            jdbcTemplate.queryForList(sql, telephoneNettoye, password);

        // Aucune ligne : téléphone ou mot de passe faux
        if (users.isEmpty()) {
            // Erreur 401 (non autorisé)
            return ResponseEntity.status(401).body(
                // Message d'erreur
                Map.of("message", "Numero de telephone ou mot de passe incorrect")
            );
        }

        // Seuls les comptes CLIENT entrent dans l'espace client :
        // un livreur ou un administrateur doit choisir son propre statut
        // Rôle de l'utilisateur trouvé
        String role = String.valueOf(users.get(0).get("role"));
        // Si ce n'est pas un client...
        if (!"CLIENT".equals(role)) {
            // ... on prépare le nom du bon statut à choisir
            String statut = "ADMIN".equals(role) ? "Administrateur" : "Livreur";
            // Erreur 403 (interdit)
            return ResponseEntity.status(403).body(
                // Message qui explique quel statut choisir
                Map.of("message", "Ce compte n'est pas un compte client. "
                    // Suite du message
                    + "Choisissez le statut \"" + statut + "\" pour vous connecter.")
            );
        }


        // Copie modifiable des informations de l'utilisateur
        Map<String, Object> reponse = new HashMap<>(users.get(0));
        // Crée le token JWT signé avec l'id et le rôle CLIENT
        // (le site l'enverra ensuite dans l'en-tête Authorization)
        reponse.put("token", jwtService.creerToken(users.get(0).get("id"), "CLIENT"));
        // Réponse 200 avec les informations de l'utilisateur et le token
        return ResponseEntity.ok(reponse);
    }

    // Deconnexion : avec JWT le serveur ne garde rien,
    // c'est le site ou le mobile qui supprime son token
    // Route POST /api/logout
    @PostMapping("/logout")
    // Méthode de déconnexion
    public ResponseEntity<?> logout() {
        // Réponse 200 avec un message
        return ResponseEntity.ok(Map.of("message", "Deconnecte"));
    }

    // Inscription d'un nouvel utilisateur
    // Route POST /api/signup
    @PostMapping("/signup")
    // Méthode d'inscription
    public ResponseEntity<?> signup(
            // Données du formulaire envoyées par React
            @RequestBody Map<String, String> data) {

        // Recuperer les informations envoyees par React
        // Nom
        String nom = data.get("nom");
        // Prénom
        String prenom = data.get("prenom");
        // Nom d'utilisateur
        String username = data.get("username");
        // Téléphone
        String telephone = data.get("telephone");
        // Mot de passe en clair (il sera crypté par PostgreSQL)
        String password = data.get("password");

        // Verifier que tous les champs sont remplis
        // Un champ est absent...
        if (nom == null || prenom == null || username == null
                // ... (suite des champs absents)
                || telephone == null || password == null
                // ... ou rempli seulement d'espaces
                || nom.isBlank() || prenom.isBlank()
                // ... (suite)
                || username.isBlank() || telephone.isBlank()
                // ... (dernier champ)
                || password.isBlank()) {

            // Erreur 400
            return ResponseEntity.badRequest().body(
                // Message d'erreur
                Map.of("message", "Tous les champs sont obligatoires")
            );
        }

        // Nettoyer le numero de telephone
        // Garde seulement les chiffres et le +
        String telephoneNettoye = telephone.replaceAll("[^0-9+]", "");

        // Verifier que le numero contient exactement 8 chiffres
        // Le numéro doit faire exactement 8 chiffres
        if (!telephoneNettoye.matches("[0-9]{8}")) {
            // Sinon erreur 400
            return ResponseEntity.badRequest().body(
                // Message d'erreur
                Map.of("message", "Numero de telephone invalide")
            );
        }

        // Verifier si le username ou le telephone existe deja
        // Requête qui compte les comptes déjà existants
        String checkSql = """
            -- Compte le nombre de lignes
            SELECT COUNT(*)
            -- Dans la table utilisateurs
            FROM utilisateurs
            -- Même username ou même téléphone
            WHERE username = ? OR telephone = ?
            """;

        // Exécute la requête et lit un seul nombre
        Integer count = jdbcTemplate.queryForObject(
            // Paramètres : la requête, le type du résultat, username et téléphone
            checkSql, Integer.class, username.trim(), telephoneNettoye
        );

        // S'il existe déjà un compte...
        if (count != null && count > 0) {
            // ... erreur 409 (conflit)
            return ResponseEntity.status(409).body(
                // Message d'erreur
                Map.of("message", "Username ou numero de telephone deja utilise")
            );
        }

        // Enregistrer l'utilisateur avec un mot de passe crypte
        // Requête d'insertion du nouveau compte
        String insertSql = """
            -- Dans la table utilisateurs
            INSERT INTO utilisateurs
            -- Colonnes remplies
            (nom, prenom, username, telephone, password_hash)
            -- gen_salt(’bf’) + crypt() : mot de passe crypté avec bcrypt (pgcrypto)
            VALUES (?, ?, ?, ?, crypt(?, gen_salt('bf')))
            """;

        // Exécute l'insertion
        jdbcTemplate.update(
            // Requête SQL
            insertSql,
            // Nom sans espaces autour
            nom.trim(),
            // Prénom
            prenom.trim(),
            // Nom d'utilisateur
            username.trim(),
            // Téléphone nettoyé
            telephoneNettoye,
            // Mot de passe (crypté par la requête)
            password
        );

        // Réponse 200
        return ResponseEntity.ok(
            // Message de succès
            Map.of("message", "Inscription reussie")
        );
    }


    // Modifier les informations personnelles d'un utilisateur
    // Route PUT /api/profile/{id}
    @PutMapping("/profile/{id}")
    // Méthode de modification du profil
    public ResponseEntity<?> modifierProfil(
            // Identifiant pris dans l'URL
            @PathVariable Integer id,
            // Nouvelles valeurs envoyées par React
            @RequestBody Map<String, String> data) {

        // Recuperer les nouvelles informations
        // Nouveau nom
        String nom = data.get("nom");
        // Nouveau prénom
        String prenom = data.get("prenom");
        // Nouveau username
        String username = data.get("username");
        // Nouveau téléphone
        String telephone = data.get("telephone");

        // Verifier que tous les champs sont remplis
        // Un champ manque...
        if (nom == null || prenom == null || username == null
                // ... (suite)
                || telephone == null
                // ... ou est vide
                || nom.isBlank() || prenom.isBlank()
                // ... (suite)
                || username.isBlank() || telephone.isBlank()) {

            // Erreur 400
            return ResponseEntity.badRequest().body(
                // Message d'erreur
                Map.of("message", "Tous les champs sont obligatoires")
            );
        }

        // Verifier le format du numero de telephone
        // Garde seulement les chiffres
        String telephoneNettoye = telephone.replaceAll("[^0-9]", "");

        // Exactement 8 chiffres obligatoires
        if (!telephoneNettoye.matches("[0-9]{8}")) {
            // Sinon erreur 400
            return ResponseEntity.badRequest().body(
                // Message d'erreur
                Map.of("message", "Numero de telephone invalide")
            );
        }

        // Verifier que le username et le telephone
        // ne sont pas deja utilises par un autre utilisateur
        // Requête de vérification des doublons
        String checkSql = """
            -- Compte les lignes
            SELECT COUNT(*)
            -- Table utilisateurs
            FROM utilisateurs
            -- Même username ou même téléphone...
            WHERE (username = ? OR telephone = ?)
            -- ... chez un AUTRE utilisateur (id différent)
            AND id <> ?
            """;

        // Exécute la requête
        Integer count = jdbcTemplate.queryForObject(
            // Requête
            checkSql,
            // Type du résultat : un entier
            Integer.class,
            // Username
            username.trim(),
            // Téléphone
            telephoneNettoye,
            // Identifiant de l'utilisateur à exclure
            id
        );

        // Doublon trouvé...
        if (count != null && count > 0) {
            // ... erreur 409
            return ResponseEntity.status(409).body(
                // Message d'erreur
                Map.of("message", "Username ou telephone deja utilise")
            );
        }

        // Mettre a jour les informations dans PostgreSQL
        // Requête de mise à jour
        String updateSql = """
            -- Table modifiée
            UPDATE utilisateurs
            -- Nouvelles valeurs
            SET nom = ?, prenom = ?, username = ?, telephone = ?
            -- Seulement la ligne de cet utilisateur
            WHERE id = ?
            """;

        // Exécute et récupère le nombre de lignes modifiées
        int lignesModifiees = jdbcTemplate.update(
            // Requête
            updateSql,
            // Nom
            nom.trim(),
            // Prénom
            prenom.trim(),
            // Username
            username.trim(),
            // Téléphone
            telephoneNettoye,
            // Identifiant
            id
        );

        // Verifier si l'utilisateur existe
        // 0 ligne modifiée : l'utilisateur n'existe pas
        if (lignesModifiees == 0) {
            // Erreur 404 (introuvable)
            return ResponseEntity.notFound().build();
        }

        // Réponse 200
        return ResponseEntity.ok(
            // Objet JSON renvoyé
            Map.of(
                // Message de succès
                "message", "Profil modifie avec succes",
                // Identifiant
                "id", id,
                // Nom enregistré
                "nom", nom.trim(),
                // Prénom enregistré
                "prenom", prenom.trim(),
                // Username enregistré
                "username", username.trim(),
                // Téléphone enregistré
                "telephone", telephoneNettoye
            )
        );
    }

}
