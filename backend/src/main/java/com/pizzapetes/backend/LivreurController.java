// Fichier : LivreurController.java
// Espace livreur : missions attribuées (US20), détail du client (US21), prise en charge (US22),
// état de la livraison (US23) et confirmation (US24). Toutes les routes exigent le rôle LIVREUR.
// Paquet du back-end
package com.pizzapetes.backend;

// Codes HTTP
import org.springframework.http.HttpStatus;
// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web de Spring
import org.springframework.web.bind.annotation.*;
// Exception qui renvoie un code HTTP d'erreur
import org.springframework.web.server.ResponseStatusException;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Objet clé/valeur modifiable
import java.util.HashMap;
// Liste
import java.util.List;
// Objet JSON
import java.util.Map;
// Ensemble de valeurs
import java.util.Set;
// Date et heure SQL
import java.sql.Timestamp;

// US20 (T29) : commandes attribuées au livreur connecté
// US21 : détail d'une livraison (client et adresse)
// US23 : mise à jour de l'état de la livraison
// US22 : prise en charge d'une livraison
// US24 : confirmation de la livraison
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
// Préfixe /api
@RequestMapping("/api")
// Début du contrôleur
public class LivreurController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public LivreurController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // US23 : états de livraison que le livreur peut choisir
    // Liste des états acceptés
    private static final Set<String> ETATS_LIVRAISON = Set.of(
        // Le livreur est en route
        "EN_ROUTE",
        // Il est proche de l'adresse
        "PROCHE",
        // Il est arrivé
        "ARRIVE",
        // Il a du retard
        "RETARD",
        // Le client ne répond pas
        "CLIENT_INJOIGNABLE"
    );

    // Corps JSON reçu : { "etat": "..." }
    public record EtatRequest(String etat) {}

    // Seul un livreur connecté peut accéder à ses missions
    // Méthode utilitaire : renvoie l'id du livreur connecté ou lève une erreur
    private Integer livreurConnecte(HttpServletRequest requete) {

        // Le rôle du token JWT doit être LIVREUR
        if (!"LIVREUR".equals(requete.getAttribute("role"))) {
            // Sinon erreur...
            throw new ResponseStatusException(
                // ... 401
                HttpStatus.UNAUTHORIZED,
                // Message
                "Accès réservé aux livreurs"
            );
        }

        // Identifiant du livreur...
        Integer livreurId =
            // ... lu dans le token JWT
            (Integer) requete.getAttribute("utilisateurId");

        // Pas d'identifiant...
        if (livreurId == null) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 401
                HttpStatus.UNAUTHORIZED,
                // Message
                "Veuillez vous connecter"
            );
        }

        // Renvoie l'identifiant du livreur
        return livreurId;
    }

    // Route GET /api/livreur/commandes
    @GetMapping("/livreur/commandes")
    // Méthode qui renvoie les missions du livreur
    public List<Map<String, Object>> commandesAttribuees(
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle et récupère l'id du livreur
        Integer livreurId = livreurConnecte(requete);

        // Les livraisons à faire d'abord, puis les plus récentes
        // Exécute la requête et renvoie directement la liste
        return jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Informations de la commande...
            SELECT c.id, c.date_commande, c.montant_total, c.statut,
                   -- ... date de livraison...
                   c.date_livraison,
                   -- ... et nombre total de pizzas (0 si aucun détail)
                   COALESCE(SUM(dc.quantite), 0) AS nombre_pizzas
            -- Table des commandes (alias c)
            FROM commandes c
            -- Jointure avec les détails pour compter les pizzas
            LEFT JOIN details_commande dc ON dc.commande_id = c.id
            -- Seulement les commandes attribuées à ce livreur
            WHERE c.livreur_id = ?
              -- Seulement les livraisons à domicile
              AND c.mode_reception = 'LIVRAISON'
              -- Sans les commandes annulées
              AND c.statut <> 'Annulee'
            -- Regroupe par commande pour faire la somme...
            GROUP BY c.id, c.date_commande, c.montant_total, c.statut,
                     -- ... (suite des colonnes)
                     c.date_livraison
            -- Les commandes livrées passent à la fin, puis les plus récentes d’abord
            ORDER BY (c.statut = ?) ASC, c.date_commande DESC
            """,
            // Transforme chaque ligne en objet
            (rs, rowNum) -> {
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
                // Nombre de pizzas
                commande.put("nombrePizzas", rs.getInt("nombre_pizzas"));
                // Date de livraison...
                commande.put("dateLivraison",
                    // ... (null si pas encore livrée)
                    rs.getTimestamp("date_livraison"));

                // Renvoie l'objet
                return commande;
            },
            // 1er paramètre : le livreur
            livreurId,
            // 2e paramètre : le statut Livree (pour le tri)
            StatutCommande.LIVREE
        );
    }

    // US21 (T31 à T33) : informations du client et adresse de livraison
    // Route GET /api/livreur/commandes/{id}
    @GetMapping("/livreur/commandes/{id}")
    // Méthode qui renvoie le détail d'une livraison
    public Map<String, Object> detailLivraison(
        // Identifiant de la commande dans l'URL
        @PathVariable Integer id,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle
        Integer livreurId = livreurConnecte(requete);

        // La commande doit être une livraison attribuée à ce livreur
        // Liste résultat (0 ou 1 commande)
        List<Map<String, Object>> resultats = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Informations de la commande...
            SELECT c.id, c.date_commande, c.montant_total, c.statut,
                   -- ... adresse...
                   c.adresse_livraison,
                   -- ... dernier état et sa date...
                   c.etat_livraison, c.date_etat_livraison,
                   -- ... date de livraison...
                   c.date_livraison,
                   -- ... nom, prénom et téléphone du client
                   u.nom, u.prenom, u.telephone
            -- Table des commandes
            FROM commandes c
            -- Jointure avec le compte du client
            JOIN utilisateurs u ON u.id = c.utilisateur_id
            -- Cette commande...
            WHERE c.id = ?
              -- ... attribuée à ce livreur...
              AND c.livreur_id = ?
              -- ... et en mode livraison
              AND c.mode_reception = 'LIVRAISON'
            """,
            // Transforme la ligne en objet
            (rs, rowNum) -> {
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
                // Adresse...
                commande.put("adresseLivraison",
                    // ... de livraison
                    rs.getString("adresse_livraison"));
                // État...
                commande.put("etatLivraison",
                    // ... de la livraison
                    rs.getString("etat_livraison"));
                // Date du dernier état...
                commande.put("dateEtatLivraison",
                    // ... (suite)
                    rs.getTimestamp("date_etat_livraison"));
                // Date de livraison...
                commande.put("dateLivraison",
                    // ... (suite)
                    rs.getTimestamp("date_livraison"));

                // T32 : nom et téléphone du client
                // Sous-objet pour le client
                Map<String, Object> client = new HashMap<>();
                // Nom
                client.put("nom", rs.getString("nom"));
                // Prénom
                client.put("prenom", rs.getString("prenom"));
                // Téléphone
                client.put("telephone", rs.getString("telephone"));
                // Ajoute le client dans la commande
                commande.put("client", client);

                // Renvoie l'objet
                return commande;
            },
            // 1er paramètre : la commande
            id,
            // 2e paramètre : le livreur
            livreurId
        );

        // Aucune ligne : pas à lui ou inexistante...
        if (resultats.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Livraison introuvable"
            );
        }

        // La commande trouvée
        Map<String, Object> commande = resultats.get(0);

        // Les pizzas à livrer
        // Liste des pizzas
        List<Map<String, Object>> articles = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Nom de la pizza, quantité, taille, pâte
            SELECT p.nom AS pizza_nom, dc.quantite, dc.taille, dc.pate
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
                // Taille
                article.put("taille", rs.getString("taille"));
                // Pâte
                article.put("pate", rs.getString("pate"));

                // Renvoie l'objet
                return article;
            },
            // Paramètre : la commande
            id
        );

        // Ajoute les pizzas à la commande
        commande.put("articles", articles);

        // Renvoie la commande complète
        return commande;
    }

    // US23 (T38) : le livreur met à jour l'état de la livraison
    // Route PUT /api/livreur/commandes/{id}/etat
    @PutMapping("/livreur/commandes/{id}/etat")
    // Méthode de mise à jour de l'état
    public Map<String, Object> mettreAJourEtat(
        // Commande dans l'URL
        @PathVariable Integer id,
        // Corps JSON avec le nouvel état
        @RequestBody EtatRequest data,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle
        Integer livreurId = livreurConnecte(requete);

        // Lit l'état envoyé (null si corps vide)
        String etat = data == null ? null : data.etat();

        // État absent ou pas dans la liste...
        if (etat == null || !ETATS_LIVRAISON.contains(etat)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "État de livraison invalide"
            );
        }

        // La commande doit être une livraison attribuée à ce livreur
        // Statut actuel de la commande
        List<String> statuts = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Lit le statut
            SELECT statut FROM commandes
            -- Cette commande...
            WHERE id = ?
              -- ... attribuée à ce livreur...
              AND livreur_id = ?
              -- ... en livraison à domicile
              AND mode_reception = 'LIVRAISON'
            """,
            // Lit la colonne statut
            (rs, rowNum) -> rs.getString("statut"),
            // Paramètre : commande
            id,
            // Paramètre : livreur
            livreurId
        );

        // Rien trouvé...
        if (statuts.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Livraison introuvable"
            );
        }

        // Une commande déjà livrée ne change plus
        // Déjà livrée...
        if (StatutCommande.LIVREE.equals(statuts.get(0))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409 (conflit)
                HttpStatus.CONFLICT,
                // Message
                "Cette commande est déjà livrée"
            );
        }

        // US22 : l'état n'a de sens qu'une fois la livraison prise en charge
        // Pas encore prise en charge...
        if (!StatutCommande.EN_LIVRAISON.equals(statuts.get(0))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Prenez d'abord la livraison en charge"
            );
        }

        // Met à jour l'état et récupère la date enregistrée
        Timestamp date = jdbcTemplate.queryForObject(
            // Début du bloc SQL
            """
            -- Table modifiée
            UPDATE commandes
            -- Nouvel état et date actuelle
            SET etat_livraison = ?, date_etat_livraison = NOW()
            -- Seulement cette commande
            WHERE id = ?
            -- Renvoie la date enregistrée
            RETURNING date_etat_livraison
            """,
            // Type du résultat
            Timestamp.class,
            // Paramètre : état
            etat,
            // Paramètre : commande
            id
        );

        // Réponse JSON
        return Map.of(
            // Message
            "message", "État de la livraison mis à jour",
            // Nouvel état
            "etatLivraison", etat,
            // Date de l'état
            "dateEtatLivraison", date
        );
    }

    // US24 (T41, T42) : le livreur confirme que la commande est remise
    // Route PUT /api/livreur/commandes/{id}/livree
    @PutMapping("/livreur/commandes/{id}/livree")
    // Méthode de confirmation
    public Map<String, Object> confirmerLivraison(
        // Commande dans l'URL
        @PathVariable Integer id,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle
        Integer livreurId = livreurConnecte(requete);

        // La commande doit être une livraison attribuée à ce livreur
        // Statut actuel
        List<String> statuts = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Lit le statut
            SELECT statut FROM commandes
            -- Cette commande...
            WHERE id = ?
              -- ... attribuée à ce livreur...
              AND livreur_id = ?
              -- ... en livraison
              AND mode_reception = 'LIVRAISON'
            """,
            // Lit la colonne statut
            (rs, rowNum) -> rs.getString("statut"),
            // Paramètre : commande
            id,
            // Paramètre : livreur
            livreurId
        );

        // Rien trouvé...
        if (statuts.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Livraison introuvable"
            );
        }

        // Statut actuel
        String statut = statuts.get(0);

        // Déjà livrée...
        if (StatutCommande.LIVREE.equals(statut)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Cette commande est déjà livrée"
            );
        }

        // On ne peut confirmer qu'une livraison en cours (prise en charge)
        // Pas encore prise en charge...
        if (!StatutCommande.EN_LIVRAISON.equals(statut)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "La livraison doit d'abord être prise en charge"
            );
        }

        // T41 : statut « Livrée » ; T42 : date de livraison
        // Passe à Livree et récupère la date
        Timestamp date = jdbcTemplate.queryForObject(
            // Début du bloc SQL
            """
            -- Table modifiée
            UPDATE commandes
            -- Statut et date de livraison = maintenant
            SET statut = ?, date_livraison = NOW()
            -- Seulement cette commande
            WHERE id = ?
            -- Renvoie la date enregistrée
            RETURNING date_livraison
            """,
            // Type du résultat
            Timestamp.class,
            // Paramètre : statut Livree
            StatutCommande.LIVREE,
            // Paramètre : commande
            id
        );

        // Réponse JSON
        return Map.of(
            // Message
            "message", "Livraison confirmée",
            // Nouveau statut
            "statut", StatutCommande.LIVREE,
            // Date de livraison
            "dateLivraison", date
        );
    }

    // US22 (T35, T36) : le livreur prend en charge une livraison
    // Route PUT /api/livreur/commandes/{id}/prise-en-charge
    @PutMapping("/livreur/commandes/{id}/prise-en-charge")
    // Méthode de prise en charge
    public Map<String, Object> prendreEnCharge(
        // Commande dans l'URL
        @PathVariable Integer id,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Vérifie le rôle
        Integer livreurId = livreurConnecte(requete);

        // T35 : la commande doit être une livraison attribuée à ce livreur
        // Statut actuel
        List<String> statuts = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Lit le statut
            SELECT statut FROM commandes
            -- Cette commande...
            WHERE id = ?
              -- ... attribuée à ce livreur...
              AND livreur_id = ?
              -- ... en livraison
              AND mode_reception = 'LIVRAISON'
            """,
            // Lit la colonne statut
            (rs, rowNum) -> rs.getString("statut"),
            // Paramètre : commande
            id,
            // Paramètre : livreur
            livreurId
        );

        // Pas attribuée à ce livreur...
        if (statuts.isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 404
                HttpStatus.NOT_FOUND,
                // Message
                "Cette livraison ne vous est pas attribuée"
            );
        }

        // Statut actuel
        String statut = statuts.get(0);

        // Déjà en livraison...
        if (StatutCommande.EN_LIVRAISON.equals(statut)) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Cette livraison est déjà prise en charge"
            );
        }

        // Ni Confirmee...
        if (!StatutCommande.CONFIRMEE.equals(statut)
            // ... ni En preparation (donc livrée ou annulée)
            && !StatutCommande.EN_PREPARATION.equals(statut)) {
            // Erreur...
            throw new ResponseStatusException(
                // ... 409
                HttpStatus.CONFLICT,
                // Message
                "Cette commande ne peut plus être prise en charge"
            );
        }

        // T36 : la livraison passe « En livraison » (en cours)
        // Met à jour la commande
        jdbcTemplate.update(
            // Début du bloc SQL
            """
            -- Table modifiée
            UPDATE commandes
            -- Nouveau statut
            SET statut = ?,
                -- Premier état : en route
                etat_livraison = 'EN_ROUTE',
                -- Date de cet état
                date_etat_livraison = NOW()
            -- Seulement cette commande
            WHERE id = ?
            """,
            // Paramètre : En livraison
            StatutCommande.EN_LIVRAISON,
            // Paramètre : commande
            id
        );

        // Réponse JSON
        return Map.of(
            // Message
            "message", "Livraison prise en charge",
            // Nouveau statut
            "statut", StatutCommande.EN_LIVRAISON,
            // État de départ
            "etatLivraison", "EN_ROUTE"
        );
    }
}
