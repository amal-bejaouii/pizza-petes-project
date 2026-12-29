// Fichier : SuiviController.java
// US17 : suivi des commandes du client, avec les étapes et l'état donné par le livreur.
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

// Objet clé/valeur modifiable
import java.util.HashMap;
// Liste
import java.util.List;
// Objet JSON
import java.util.Map;

// US17 (T22) : suivi des commandes du client connecté
// US23 (T39) : avec l'état de livraison donné par le livreur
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
public class SuiviController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public SuiviController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Route GET /api/commandes/suivi (appelée toutes les 5 secondes par le site)
    @GetMapping("/commandes/suivi")
    // Méthode de suivi
    public List<Map<String, Object>> suivi(HttpServletRequest requete) {

        // Identifiant du client...
        Integer utilisateurId =
            // ... lu dans le token JWT
            (Integer) requete.getAttribute("utilisateurId");

        // Pas connecté...
        if (utilisateurId == null) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 401
                HttpStatus.UNAUTHORIZED,
                // Message
                "Veuillez vous connecter"
            );
        }

        // Seules les commandes du client connecté sont renvoyées
        // Exécute et renvoie la liste
        return jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Informations de la commande...
            SELECT id, date_commande, montant_total, statut, mode_reception,
                   -- ... état du livreur et dates
                   etat_livraison, date_etat_livraison, date_livraison
            -- Table des commandes
            FROM commandes
            -- Seulement celles de ce client
            WHERE utilisateur_id = ?
            -- Les plus récentes d’abord
            ORDER BY date_commande DESC
            """,
            // Transforme chaque ligne
            (rs, rowNum) -> {
                // Mode de réception
                String mode = rs.getString("mode_reception");
                // Statut actuel
                String statut = rs.getString("statut");

                // Nouvel objet
                Map<String, Object> commande = new HashMap<>();
                // Identifiant
                commande.put("id", rs.getInt("id"));
                // Date
                commande.put("date", rs.getTimestamp("date_commande"));
                // Total
                commande.put("total", rs.getBigDecimal("montant_total"));
                // Statut
                commande.put("statut", statut);
                // Mode
                commande.put("modeReception", mode);
                // Liste des étapes selon le mode (pour la barre d'avancement)
                commande.put("etapes", StatutCommande.etapes(mode));

                // US23 (T39) : dernier état donné par le livreur
                // Dernier état du livreur
                commande.put("etatLivraison", rs.getString("etat_livraison"));
                // Date de cet état...
                commande.put("dateEtatLivraison",
                    // ... (suite)
                    rs.getTimestamp("date_etat_livraison"));

                // US24 (T42) : date de remise au client
                // Date de livraison...
                commande.put("dateLivraison",
                    // ... (suite)
                    rs.getTimestamp("date_livraison"));

                // Renvoie l'objet
                return commande;
            },
            // Paramètre : client
            utilisateurId
        );
    }
}
