// Fichier : StatistiquesController.java
// US31 : tableau de bord de l'administrateur (ventes, commandes, top pizzas, ventes par jour).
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

// Date et heure SQL
import java.sql.Timestamp;
// Date du jour (sans heure)
import java.time.LocalDate;
// Objet clé/valeur modifiable
import java.util.HashMap;
// Objet JSON
import java.util.Map;

// US31 : statistiques de la pizzeria pour l'administrateur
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
public class StatistiquesController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public StatistiquesController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // jours = 7, 30 ou 0 (depuis le début)
    // Route GET /api/admin/statistiques?jours=...
    @GetMapping("/statistiques")
    // Méthode qui calcule les statistiques
    public Map<String, Object> statistiques(
        // Paramètre jours de l'URL (30 par défaut)
        @RequestParam(defaultValue = "30") int jours,
        // Requête HTTP (token JWT)
        HttpServletRequest requete
    ) {

        // Rôle différent de ADMIN...
        if (!"ADMIN".equals(requete.getAttribute("role"))) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 401
                HttpStatus.UNAUTHORIZED,
                // Message
                "Accès réservé aux administrateurs"
            );
        }

        // Seules les valeurs 0, 7 et 30 sont acceptées
        if (jours != 0 && jours != 7 && jours != 30) {
            // Sinon erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Période invalide"
            );
        }

        // Début de la période (très ancien si « depuis le début »)
        // Date de début de la période :
        Timestamp debut = Timestamp.valueOf(
            // si jours = 0...
            (jours == 0
                // ... le 1er janvier 2000 (tout l'historique)...
                ? LocalDate.of(2000, 1, 1)
                // ... sinon aujourd'hui moins (jours - 1) jours...
                : LocalDate.now().minusDays(jours - 1)
            // ... à minuit
            ).atStartOfDay()
        );

        // Objet JSON du résultat
        Map<String, Object> resultat = new HashMap<>();
        // Rappelle la période choisie
        resultat.put("jours", jours);

        // T58 : ventes et nombre de commandes (hors commandes annulées)
        // Ajoute le résumé (une seule ligne de résultat)
        resultat.put("resume", jdbcTemplate.queryForMap(
            // Début du bloc SQL
            """
            -- Plusieurs calculs en une requête :
            SELECT
                -- nombre de commandes non annulées (FILTER = compte seulement les lignes qui respectent la condition)
                COUNT(*) FILTER (WHERE statut <> 'Annulee') AS commandes,
                -- somme des ventes...
                COALESCE(SUM(montant_total)
                    -- ... hors annulées (0 s’il n’y en a aucune)
                    FILTER (WHERE statut <> 'Annulee'), 0) AS ventes,
                -- panier moyen...
                COALESCE(AVG(montant_total)
                    -- ... hors annulées
                    FILTER (WHERE statut <> 'Annulee'), 0) AS panier_moyen,
                -- nombre de commandes annulées
                COUNT(*) FILTER (WHERE statut = 'Annulee') AS annulees,
                -- nombre de commandes terminées...
                COUNT(*) FILTER (WHERE statut IN ('Livree', 'Recuperee'))
                    -- ... (livrées ou récupérées)
                    AS terminees,
                -- nombre de livraisons...
                COUNT(*) FILTER (WHERE statut <> 'Annulee'
                    -- ... hors annulées
                    AND mode_reception = 'LIVRAISON') AS livraisons,
                -- nombre de retraits...
                COUNT(*) FILTER (WHERE statut <> 'Annulee'
                    -- ... hors annulées
                    AND mode_reception = 'RETRAIT') AS retraits
            -- Table des commandes
            FROM commandes
            -- Seulement depuis la date de début
            WHERE date_commande >= ?
            """,
            // Paramètre : date de début
            debut
        ));

        // T59 : pizzas les plus commandées
        // Ajoute le classement des pizzas
        resultat.put("topPizzas", jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Nom de la pizza...
            SELECT p.nom,
                   -- ... quantité totale vendue...
                   SUM(dc.quantite) AS quantite,
                   -- ... chiffre d’affaires de la pizza
                   SUM(dc.quantite * dc.prix_unitaire) AS ventes
            -- Table des détails
            FROM details_commande dc
            -- Jointure avec la commande (pour le statut et la date)
            JOIN commandes c ON c.id = dc.commande_id
            -- Jointure avec la pizza (pour le nom)
            JOIN pizzas p ON p.id = dc.pizza_id
            -- Sans les commandes annulées
            WHERE c.statut <> 'Annulee'
              -- Depuis la date de début
              AND c.date_commande >= ?
            -- Regroupe par pizza
            GROUP BY p.nom
            -- Les plus vendues d’abord
            ORDER BY quantite DESC, ventes DESC
            -- Seulement les 5 premières
            LIMIT 5
            """,
            // Paramètre : date de début
            debut
        ));

        // Ventes par jour (les 7 ou 30 derniers jours, 30 pour « tout »)
        // Nombre de jours du graphique : 7, sinon 30
        int joursGraphique = jours == 7 ? 7 : 30;

        // Ajoute les ventes jour par jour
        resultat.put("ventesParJour", jdbcTemplate.queryForList(
            // Début du bloc SQL
            """
            -- Le jour au format AAAA-MM-JJ...
            SELECT TO_CHAR(j.jour, 'YYYY-MM-DD') AS jour,
                   -- ... nombre de commandes ce jour-là...
                   COUNT(c.id) AS commandes,
                   -- ... et total des ventes (0 si aucune)
                   COALESCE(SUM(c.montant_total), 0) AS ventes
            -- generate_series crée une ligne par jour...
            FROM generate_series(
                     -- ... du premier jour de la période...
                     CURRENT_DATE - (? - 1) * INTERVAL '1 day',
                     -- ... jusqu’à aujourd’hui...
                     CURRENT_DATE,
                     -- ... avec un pas d’un jour
                     INTERVAL '1 day'
                 -- La série s’appelle j, sa colonne jour
                 ) AS j(jour)
            -- Jointure facultative : un jour sans commande garde 0
            LEFT JOIN commandes c
                   -- Même date (sans l’heure)
                   ON c.date_commande::date = j.jour::date
                  -- Sans les commandes annulées
                  AND c.statut <> 'Annulee'
            -- Regroupe par jour
            GROUP BY j.jour
            -- Dans l’ordre chronologique
            ORDER BY j.jour
            """,
            // Paramètre : nombre de jours
            joursGraphique
        ));

        // Renvoie toutes les statistiques en JSON
        return resultat;
    }
}
