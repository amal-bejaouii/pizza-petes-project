// Fichier : AdminController.java
// US26 : l'administrateur consulte, modifie et supprime les comptes clients et livreurs.
// Paquet du back-end
package com.pizzapetes.backend;

// Erreur levée quand une contrainte SQL est violée (clé étrangère...)
import org.springframework.dao.DataIntegrityViolationException;
// Erreur levée quand une valeur UNIQUE existe déjà
import org.springframework.dao.DuplicateKeyException;
// Codes HTTP
import org.springframework.http.HttpStatus;
// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Transaction : tout réussit ou tout est annulé
import org.springframework.transaction.annotation.Transactional;
// Annotations web
import org.springframework.web.bind.annotation.*;
// Exception qui renvoie un code HTTP
import org.springframework.web.server.ResponseStatusException;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Liste
import java.util.List;
// Objet JSON
import java.util.Map;
// Ensemble de valeurs
import java.util.Set;

// US26 : gestion des comptes clients et livreurs par l'administrateur
// Contrôleur REST
@RestController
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
// Routes préfixées par /api/admin
@RequestMapping("/api/admin")
// Début du contrôleur
public class AdminController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Rôles que l'administrateur peut gérer (jamais les comptes ADMIN)
    // Ensemble des rôles modifiables
    private static final Set<String> ROLES_GERES = Set.of("CLIENT", "LIVREUR");

    // Constructeur : Spring injecte le JdbcTemplate
    public AdminController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Corps JSON reçu pour modifier un compte
    public record UtilisateurRequest(
        // Nom
        String nom,
        // Prénom
        String prenom,
        // Nom d'utilisateur
        String username,
        // Téléphone
        String telephone,
        // Rôle (CLIENT ou LIVREUR)
        String role
    ) {}

    // Seul un administrateur connecté peut gérer les comptes
    // Méthode de contrôle du rôle
    private void verifierAdmin(HttpServletRequest requete) {
        // Si le rôle du token JWT n'est pas ADMIN...
        if (!"ADMIN".equals(requete.getAttribute("role"))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 401
                HttpStatus.UNAUTHORIZED,
                // Message
                "Accès réservé aux administrateurs"
            );
        }
    }

    // Rôle du compte (un compte sans rôle est un client)
    // Renvoie le rôle d'un compte, ou 404 si ce n'est pas un client/livreur
    private String roleDuCompte(Integer id) {
        // Exécute la requête
        List<String> roles = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Rôle en majuscules, CLIENT si vide
            SELECT UPPER(COALESCE(role, 'CLIENT')) AS role
            -- Ligne de ce compte
            FROM utilisateurs WHERE id = ?
            """,
            // Lit la colonne role
            (rs, rowNum) -> rs.getString("role"),
            // Paramètre : identifiant
            id
        );

        // Compte inexistant ou compte ADMIN (non géré)...
        if (roles.isEmpty() || !ROLES_GERES.contains(roles.get(0))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Compte introuvable"
            );
        }

        // Renvoie le rôle
        return roles.get(0);
    }

    // T43 : liste des comptes clients et livreurs
    // Route GET /api/admin/utilisateurs
    @GetMapping("/utilisateurs")
    // Méthode qui renvoie la liste des comptes
    public List<Map<String, Object>> listeUtilisateurs(HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);

        // Exécute et renvoie la liste
        return jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Colonnes renvoyées...
            SELECT id, nom, prenom, username, telephone,
                   -- ... avec le rôle en majuscules
                   UPPER(COALESCE(role, 'CLIENT')) AS role
            -- Table des comptes
            FROM utilisateurs
            -- Seulement les clients et les livreurs
            WHERE UPPER(COALESCE(role, 'CLIENT')) IN ('CLIENT', 'LIVREUR')
            -- Tri par rôle, puis nom et prénom
            ORDER BY UPPER(COALESCE(role, 'CLIENT')), nom, prenom
            """
        );
    }

    // T44 : modifier un compte
    // Route PUT /api/admin/utilisateurs/{id}
    @PutMapping("/utilisateurs/{id}")
    // Méthode de modification
    public Map<String, Object> modifierUtilisateur(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Corps JSON
        @RequestBody UtilisateurRequest data,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Vérifie que le compte existe et est géré (sinon 404)
        roleDuCompte(id);

        // Corps absent...
        if (data == null
            // ... ou nom vide...
            || estVide(data.nom())
            // ... ou prénom vide...
            || estVide(data.prenom())
            // ... ou username vide...
            || estVide(data.username())
            // ... ou téléphone vide
            || estVide(data.telephone())) {

            // Erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Tous les champs sont obligatoires"
            );
        }

        // Téléphone nettoyé (chiffres et + seulement)
        String telephone = data.telephone().replaceAll("[^0-9+]", "");

        // Moins de 8 caractères...
        if (telephone.length() < 8) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Numéro de téléphone invalide"
            );
        }

        // Rôle demandé...
        String role = data.role() == null
            // ... vide s'il est absent...
            ? ""
            // ... sinon sans espaces et en majuscules
            : data.role().trim().toUpperCase();

        // Rôle non autorisé...
        if (!ROLES_GERES.contains(role)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Rôle invalide"
            );
        }

        // Essaie de modifier le compte
        try {
            // Exécute la mise à jour
            jdbcTemplate.update(
                // Début du bloc SQL
                """
                -- Table modifiée
                UPDATE utilisateurs
                -- Nouvelles valeurs
                SET nom = ?, prenom = ?, username = ?, telephone = ?, role = ?
                -- Seulement ce compte
                WHERE id = ?
                """,
                // Nom
                data.nom().trim(),
                // Prénom
                data.prenom().trim(),
                // Username
                data.username().trim(),
                // Téléphone nettoyé
                telephone,
                // Rôle
                role,
                // Identifiant
                id
            );
        // Username ou téléphone déjà pris par un autre compte...
        } catch (DuplicateKeyException e) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Ce nom d'utilisateur ou ce téléphone est déjà utilisé"
            );
        }

        // Renvoie le compte modifié
        return jdbcTemplate.queryForMap(
            // Début du bloc SQL
            """
            -- Colonnes renvoyées...
            SELECT id, nom, prenom, username, telephone,
                   -- ... avec le rôle en majuscules
                   UPPER(COALESCE(role, 'CLIENT')) AS role
            -- Ligne de ce compte
            FROM utilisateurs WHERE id = ?
            """,
            // Paramètre : identifiant
            id
        );
    }

    // T45 : supprimer un compte
    // Route DELETE /api/admin/utilisateurs/{id}
    @DeleteMapping("/utilisateurs/{id}")
    // Les deux suppressions se font dans une seule transaction
    @Transactional
    // Méthode de suppression
    public Map<String, Object> supprimerUtilisateur(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Rôle du compte à supprimer (404 sinon)
        String role = roleDuCompte(id);

        // Un client qui a des commandes garde son compte (historique)
        // Si c'est un client...
        if ("CLIENT".equals(role)) {
            // ... on compte ses commandes
            Integer commandes = jdbcTemplate.queryForObject(
                // Requête SQL
                "SELECT COUNT(*) FROM commandes WHERE utilisateur_id = ?",
                // Type du résultat
                Integer.class,
                // Paramètre : identifiant
                id
            );

            // Il a des commandes...
            if (commandes != null && commandes > 0) {
                // ... erreur...
                throw new ResponseStatusException(
                    // ... 409
                    HttpStatus.CONFLICT,
                    // Message
                    "Ce client a des commandes : son compte ne peut pas être supprimé"
                );
            }
        }

        // Un livreur avec une livraison en cours ne peut pas être supprimé
        // Si c'est un livreur...
        if ("LIVREUR".equals(role)) {
            // ... on compte ses livraisons pas terminées
            Integer enCours = jdbcTemplate.queryForObject(
                // Début du bloc SQL
                """
                -- Compte les commandes...
                SELECT COUNT(*) FROM commandes
                -- ... affectées à lui, sauf Livree et Annulee
                WHERE livreur_id = ? AND statut NOT IN (?, ?)
                """,
                // Type du résultat
                Integer.class,
                // Paramètre : livreur
                id,
                // Paramètre : Livree
                StatutCommande.LIVREE,
                // Paramètre : Annulee
                StatutCommande.ANNULEE
            );

            // Il en a...
            if (enCours != null && enCours > 0) {
                // ... erreur...
                throw new ResponseStatusException(
                    // ... 409
                    HttpStatus.CONFLICT,
                    // Message
                    "Ce livreur a des livraisons en cours : réaffectez-les d'abord"
                );
            }
        }

        // Essaie de supprimer
        try {
            // D'abord ses favoris...
            jdbcTemplate.update(
                // ... (sinon la clé étrangère bloque)
                "DELETE FROM favoris WHERE utilisateur_id = ?",
                // Paramètre : identifiant
                id
            );

            // Puis le compte lui-même
            jdbcTemplate.update(
                // Requête SQL
                "DELETE FROM utilisateurs WHERE id = ?",
                // Paramètre : identifiant
                id
            );
        // Le compte est encore référencé ailleurs...
        } catch (DataIntegrityViolationException e) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Ce compte est encore utilisé : suppression impossible"
            );
        }

        // Réponse JSON de succès
        return Map.of("message", "Compte supprimé");
    }

    // Petite méthode : vrai si le texte est absent ou vide
    private static boolean estVide(String valeur) {
        // null ou seulement des espaces
        return valeur == null || valeur.isBlank();
    }
}
