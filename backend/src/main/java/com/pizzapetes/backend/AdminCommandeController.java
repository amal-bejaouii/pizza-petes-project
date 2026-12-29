// Fichier : AdminCommandeController.java
// Espace administrateur : liste et détail des commandes, changement de statut (US29)
// et affectation des livraisons aux livreurs (US30). Toutes les routes exigent le rôle ADMIN.
// Paquet du back-end
package com.pizzapetes.backend;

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

// Liste modifiable
import java.util.ArrayList;
// Objet clé/valeur modifiable
import java.util.HashMap;
// Liste
import java.util.List;
// Objet JSON
import java.util.Map;

// US29 : consulter et gérer les commandes
// US30 : affecter les commandes aux livreurs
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
// Toutes les routes commencent par /api/admin
@RequestMapping("/api/admin")
// Début du contrôleur
public class AdminCommandeController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public AdminCommandeController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Corps JSON reçu : { "statut": "..." }
    public record StatutRequest(String statut) {}

    // Corps JSON reçu : { "livreurId": 5 } (null pour retirer le livreur)
    public record AffectationRequest(Integer livreurId) {}

    // Vérifie que le token JWT est celui d'un administrateur
    private void verifierAdmin(HttpServletRequest requete) {
        // Si le rôle n'est pas ADMIN...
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

    // Statut et mode de réception d'une commande (404 si elle n'existe pas)
    // Renvoie le statut et le mode d'une commande
    private Map<String, Object> commandeExistante(Integer id) {
        // Exécute la requête
        List<Map<String, Object>> resultats = jdbcTemplate.queryForList(
            // Requête SQL avec un paramètre
            "SELECT statut, mode_reception FROM commandes WHERE id = ?",
            // Paramètre : identifiant
            id
        );

        // Commande inexistante...
        if (resultats.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Commande introuvable"
            );
        }

        // Renvoie la ligne trouvée
        return resultats.get(0);
    }

    // Début de requête commune, réutilisée par la liste et le détail
    private static final String SELECT_COMMANDES = """
        -- Informations de la commande...
        SELECT c.id, c.date_commande, c.montant_total, c.statut,
               -- ... mode, adresse, livreur...
               c.mode_reception, c.adresse_livraison, c.livreur_id,
               -- ... date de livraison...
               c.date_livraison,
               -- ... nom du client...
               u.nom AS client_nom, u.prenom AS client_prenom,
               -- ... téléphone du client...
               u.telephone AS client_telephone,
               -- ... nom du livreur...
               l.nom AS livreur_nom, l.prenom AS livreur_prenom,
               -- ... sous-requête : nombre de pizzas de la commande...
               (SELECT COALESCE(SUM(dc.quantite), 0)
                -- ... dans la table des détails...
                FROM details_commande dc
                -- ... de cette commande
                WHERE dc.commande_id = c.id) AS nombre_pizzas
        -- Table des commandes
        FROM commandes c
        -- Jointure avec le client (u)
        JOIN utilisateurs u ON u.id = c.utilisateur_id
        -- Jointure facultative avec le livreur (l) : LEFT JOIN car il peut ne pas y en avoir
        LEFT JOIN utilisateurs l ON l.id = c.livreur_id
        """;

    // Transforme une ligne SQL en objet JSON
    private Map<String, Object> lireCommande(java.sql.ResultSet rs)
        // Peut lever une erreur SQL
        throws java.sql.SQLException {

        // Nouvel objet
        Map<String, Object> commande = new HashMap<>();

        // Identifiant
        commande.put("id", rs.getInt("id"));
        // Date
        commande.put("date", rs.getTimestamp("date_commande"));
        // Total
        commande.put("total", rs.getBigDecimal("montant_total"));
        // Statut
        commande.put("statut", rs.getString("statut"));
        // Mode de réception
        commande.put("modeReception", rs.getString("mode_reception"));
        // Adresse
        commande.put("adresseLivraison", rs.getString("adresse_livraison"));
        // Date de livraison
        commande.put("dateLivraison", rs.getTimestamp("date_livraison"));
        // Nombre de pizzas
        commande.put("nombrePizzas", rs.getInt("nombre_pizzas"));
        // Nom complet du client...
        commande.put("client",
            // ... prénom + nom
            rs.getString("client_prenom") + " " + rs.getString("client_nom"));
        // Téléphone du client
        commande.put("clientTelephone", rs.getString("client_telephone"));

        // Identifiant du livreur (0 si NULL)
        int livreurId = rs.getInt("livreur_id");
        // wasNull() : vrai si la colonne était NULL ; on met alors null
        commande.put("livreurId", rs.wasNull() ? null : livreurId);
        // Nom du livreur ou null...
        commande.put("livreur", rs.wasNull()
            // ... s'il n'y en a pas...
            ? null
            // ... sinon prénom + nom
            : rs.getString("livreur_prenom") + " " + rs.getString("livreur_nom"));

        // Étapes possibles selon le mode...
        commande.put("etapes", StatutCommande.etapes(
            // ... (livraison ou retrait)
            rs.getString("mode_reception")));

        // Renvoie l'objet
        return commande;
    }

    // T52 : liste de toutes les commandes, les plus récentes d'abord
    // Route GET /api/admin/commandes
    @GetMapping("/commandes")
    // Méthode qui renvoie toutes les commandes
    public List<Map<String, Object>> listeCommandes(HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);

        // Exécute et renvoie la liste
        return jdbcTemplate.query(
            // Requête commune + tri par date décroissante
            SELECT_COMMANDES + " ORDER BY c.date_commande DESC",
            // Chaque ligne est convertie par lireCommande
            (rs, rowNum) -> lireCommande(rs)
        );
    }

    // T53 : détail d'une commande
    // Route GET /api/admin/commandes/{id}
    @GetMapping("/commandes/{id}")
    // Méthode de détail
    public Map<String, Object> detailCommande(
        // Identifiant dans l'URL
        @PathVariable Integer id,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);

        // Cherche la commande
        List<Map<String, Object>> resultats = jdbcTemplate.query(
            // Requête commune + filtre sur l'id
            SELECT_COMMANDES + " WHERE c.id = ?",
            // Conversion de la ligne
            (rs, rowNum) -> lireCommande(rs),
            // Paramètre : identifiant
            id
        );

        // Rien trouvé...
        if (resultats.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Commande introuvable"
            );
        }

        // La commande trouvée
        Map<String, Object> commande = resultats.get(0);

        // Ajoute la liste des pizzas
        commande.put("articles", jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Nom, quantité, prix...
            SELECT p.nom AS pizza_nom, dc.quantite, dc.prix_unitaire,
                   -- ... et personnalisation
                   dc.taille, dc.pate, dc.garnitures
            -- Table des détails
            FROM details_commande dc
            -- Jointure pour le nom de la pizza
            JOIN pizzas p ON p.id = dc.pizza_id
            -- Seulement cette commande
            WHERE dc.commande_id = ?
            -- Dans l’ordre d’ajout
            ORDER BY dc.id
            """,
            // Transforme chaque ligne
            (rs, rowNum) -> {
                // Nouvel objet
                Map<String, Object> article = new HashMap<>();
                // Nom de la pizza
                article.put("pizzaNom", rs.getString("pizza_nom"));
                // Quantité
                article.put("quantite", rs.getInt("quantite"));
                // Prix unitaire
                article.put("prixUnitaire", rs.getBigDecimal("prix_unitaire"));
                // Taille
                article.put("taille", rs.getString("taille"));
                // Pâte
                article.put("pate", rs.getString("pate"));
                // Garnitures
                article.put("garnitures", rs.getString("garnitures"));
                // Renvoie l'objet
                return article;
            },
            // Paramètre : identifiant
            id
        ));

        // Renvoie la commande complète
        return commande;
    }

    // T54 : modifier le statut ou annuler une commande
    // Route PUT /api/admin/commandes/{id}/statut
    @PutMapping("/commandes/{id}/statut")
    // Méthode de changement de statut
    public Map<String, Object> modifierStatut(
        // Commande dans l'URL
        @PathVariable Integer id,
        // Corps JSON avec le nouveau statut
        @RequestBody StatutRequest data,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Statut et mode actuels (404 si la commande n'existe pas)
        Map<String, Object> commande = commandeExistante(id);

        // Statut actuel
        String actuel = (String) commande.get("statut");
        // Mode de réception
        String mode = (String) commande.get("mode_reception");
        // Statut demandé (null si corps vide)
        String nouveau = data == null ? null : data.statut();

        // Commande déjà terminée...
        if (StatutCommande.estTerminee(actuel)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Cette commande est terminée : son statut ne change plus"
            );
        }

        // Statuts autorisés : les étapes du mode...
        List<String> autorises = new ArrayList<>(StatutCommande.etapes(mode));
        // ... plus l'annulation
        autorises.add(StatutCommande.ANNULEE);

        // Statut absent ou non autorisé...
        if (nouveau == null || !autorises.contains(nouveau)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Statut invalide pour cette commande"
            );
        }

        // Met à jour la commande
        jdbcTemplate.update(
            // Début du bloc SQL
            """
            -- Table modifiée
            UPDATE commandes
            -- Nouveau statut
            SET statut = ?,
                -- Date de livraison :
                date_livraison = CASE
                    -- si le nouveau statut est Livree ou Recuperee, on met la date actuelle
                    WHEN ? IN ('Livree', 'Recuperee') THEN NOW()
                    -- sinon on garde l’ancienne valeur
                    ELSE date_livraison
                -- Fin du CASE
                END
            -- Seulement cette commande
            WHERE id = ?
            """,
            // Paramètre : nouveau statut (pour SET)
            nouveau,
            // Paramètre : nouveau statut (pour le CASE)
            nouveau,
            // Paramètre : identifiant
            id
        );

        // Réponse JSON
        return Map.of(
            // Message selon le cas :
            "message", StatutCommande.ANNULEE.equals(nouveau)
                // annulation...
                ? "Commande annulée"
                // ... ou simple mise à jour
                : "Statut mis à jour",
            // Nouveau statut
            "statut", nouveau
        );
    }

    // T56 : livreurs disponibles, avec leurs livraisons en cours
    // Route GET /api/admin/livreurs
    @GetMapping("/livreurs")
    // Méthode qui renvoie les livreurs
    public List<Map<String, Object>> listeLivreurs(HttpServletRequest requete) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);

        // Exécute et renvoie la liste
        return jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Identité du livreur...
            SELECT u.id, u.nom, u.prenom, u.telephone,
                   -- ... sous-requête : nombre de commandes...
                   (SELECT COUNT(*) FROM commandes c
                    -- ... affectées à ce livreur...
                    WHERE c.livreur_id = u.id
                      -- ... pas encore livrées ni annulées...
                      AND c.statut NOT IN ('Livree', 'Annulee'))
                       -- ... nommé livraisons_en_cours
                       AS livraisons_en_cours
            -- Table des comptes
            FROM utilisateurs u
            -- Seulement les livreurs
            WHERE UPPER(u.role) = 'LIVREUR'
            -- Triés par nom puis prénom
            ORDER BY u.nom, u.prenom
            """
        );
    }

    // T57 : enregistrer l'affectation d'une commande à un livreur
    // Route PUT /api/admin/commandes/{id}/livreur
    @PutMapping("/commandes/{id}/livreur")
    // Méthode d'affectation
    public Map<String, Object> affecterLivreur(
        // Commande dans l'URL
        @PathVariable Integer id,
        // Corps JSON avec l'id du livreur
        @RequestBody AffectationRequest data,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle ADMIN
        verifierAdmin(requete);
        // Statut et mode (404 si inexistante)
        Map<String, Object> commande = commandeExistante(id);

        // Seules les livraisons à domicile ont un livreur
        if (!"LIVRAISON".equals(commande.get("mode_reception"))) {
            // Sinon erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Seules les commandes en livraison ont un livreur"
            );
        }

        // Commande terminée...
        if (StatutCommande.estTerminee((String) commande.get("statut"))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Cette commande est terminée : elle ne peut plus être affectée"
            );
        }

        // Livreur choisi (null = retirer l'affectation)
        Integer livreurId = data == null ? null : data.livreurId();

        // Si un livreur est choisi...
        if (livreurId != null) {
            // ... on vérifie que ce compte est bien un livreur
            Integer estLivreur = jdbcTemplate.queryForObject(
                // Début du bloc SQL
                """
                -- Compte les lignes
                SELECT COUNT(*) FROM utilisateurs
                -- Ce compte avec le rôle LIVREUR
                WHERE id = ? AND UPPER(role) = 'LIVREUR'
                """,
                // Type du résultat
                Integer.class,
                // Paramètre : identifiant du livreur
                livreurId
            );

            // Ce n'est pas un livreur...
            if (estLivreur == null || estLivreur == 0) {
                // ... erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Ce compte n'est pas un livreur"
                );
            }
        }

        // Enregistre l'affectation
        jdbcTemplate.update(
            // Requête : met le livreur sur la commande
            "UPDATE commandes SET livreur_id = ? WHERE id = ?",
            // Paramètre : livreur (ou null)
            livreurId,
            // Paramètre : commande
            id
        );

        // Réponse JSON
        return Map.of(
            // Message selon le cas :
            "message", livreurId == null
                // affectation retirée...
                ? "Affectation retirée"
                // ... ou commande affectée
                : "Commande affectée au livreur"
        );
    }
}
