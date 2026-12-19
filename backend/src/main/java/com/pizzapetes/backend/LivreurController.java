package com.pizzapetes.backend;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.sql.Timestamp;

// US20 (T29) : commandes attribuées au livreur connecté
// US21 : détail d'une livraison (client et adresse)
// US23 : mise à jour de l'état de la livraison
// US22 : prise en charge d'une livraison
// US24 : confirmation de la livraison
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api")
public class LivreurController {

    private final JdbcTemplate jdbcTemplate;

    public LivreurController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // US23 : états de livraison que le livreur peut choisir
    private static final Set<String> ETATS_LIVRAISON = Set.of(
        "EN_ROUTE",
        "PROCHE",
        "ARRIVE",
        "RETARD",
        "CLIENT_INJOIGNABLE"
    );

    public record EtatRequest(String etat) {}

    // Seul un livreur connecté peut accéder à ses missions
    private Integer livreurConnecte(HttpSession session) {

        if (!"LIVREUR".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Accès réservé aux livreurs"
            );
        }

        Integer livreurId =
            (Integer) session.getAttribute("utilisateurId");

        if (livreurId == null) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Veuillez vous connecter"
            );
        }

        return livreurId;
    }

    @GetMapping("/livreur/commandes")
    public List<Map<String, Object>> commandesAttribuees(
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        // Les livraisons à faire d'abord, puis les plus récentes
        return jdbcTemplate.query(
            """
            SELECT c.id, c.date_commande, c.montant_total, c.statut,
                   c.date_livraison,
                   COALESCE(SUM(dc.quantite), 0) AS nombre_pizzas
            FROM commandes c
            LEFT JOIN details_commande dc ON dc.commande_id = c.id
            WHERE c.livreur_id = ?
              AND c.mode_reception = 'LIVRAISON'
              AND c.statut <> 'Annulee'
            GROUP BY c.id, c.date_commande, c.montant_total, c.statut,
                     c.date_livraison
            ORDER BY (c.statut = ?) ASC, c.date_commande DESC
            """,
            (rs, rowNum) -> {
                Map<String, Object> commande = new HashMap<>();

                commande.put("id", rs.getInt("id"));
                commande.put("date", rs.getTimestamp("date_commande"));
                commande.put("total", rs.getBigDecimal("montant_total"));
                commande.put("statut", rs.getString("statut"));
                commande.put("nombrePizzas", rs.getInt("nombre_pizzas"));
                commande.put("dateLivraison",
                    rs.getTimestamp("date_livraison"));

                return commande;
            },
            livreurId,
            StatutCommande.LIVREE
        );
    }

    // US21 (T31 à T33) : informations du client et adresse de livraison
    @GetMapping("/livreur/commandes/{id}")
    public Map<String, Object> detailLivraison(
        @PathVariable Integer id,
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        // La commande doit être une livraison attribuée à ce livreur
        List<Map<String, Object>> resultats = jdbcTemplate.query(
            """
            SELECT c.id, c.date_commande, c.montant_total, c.statut,
                   c.adresse_livraison,
                   c.etat_livraison, c.date_etat_livraison,
                   c.date_livraison,
                   u.nom, u.prenom, u.telephone
            FROM commandes c
            JOIN utilisateurs u ON u.id = c.utilisateur_id
            WHERE c.id = ?
              AND c.livreur_id = ?
              AND c.mode_reception = 'LIVRAISON'
            """,
            (rs, rowNum) -> {
                Map<String, Object> commande = new HashMap<>();

                commande.put("id", rs.getInt("id"));
                commande.put("date", rs.getTimestamp("date_commande"));
                commande.put("total", rs.getBigDecimal("montant_total"));
                commande.put("statut", rs.getString("statut"));
                commande.put("adresseLivraison",
                    rs.getString("adresse_livraison"));
                commande.put("etatLivraison",
                    rs.getString("etat_livraison"));
                commande.put("dateEtatLivraison",
                    rs.getTimestamp("date_etat_livraison"));
                commande.put("dateLivraison",
                    rs.getTimestamp("date_livraison"));

                // T32 : nom et téléphone du client
                Map<String, Object> client = new HashMap<>();
                client.put("nom", rs.getString("nom"));
                client.put("prenom", rs.getString("prenom"));
                client.put("telephone", rs.getString("telephone"));
                commande.put("client", client);

                return commande;
            },
            id,
            livreurId
        );

        if (resultats.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Livraison introuvable"
            );
        }

        Map<String, Object> commande = resultats.get(0);

        // Les pizzas à livrer
        List<Map<String, Object>> articles = jdbcTemplate.query(
            """
            SELECT p.nom AS pizza_nom, dc.quantite, dc.taille, dc.pate
            FROM details_commande dc
            JOIN pizzas p ON p.id = dc.pizza_id
            WHERE dc.commande_id = ?
            ORDER BY dc.id
            """,
            (rs, rowNum) -> {
                Map<String, Object> article = new HashMap<>();

                article.put("pizzaNom", rs.getString("pizza_nom"));
                article.put("quantite", rs.getInt("quantite"));
                article.put("taille", rs.getString("taille"));
                article.put("pate", rs.getString("pate"));

                return article;
            },
            id
        );

        commande.put("articles", articles);

        return commande;
    }

    // US23 (T38) : le livreur met à jour l'état de la livraison
    @PutMapping("/livreur/commandes/{id}/etat")
    public Map<String, Object> mettreAJourEtat(
        @PathVariable Integer id,
        @RequestBody EtatRequest data,
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        String etat = data == null ? null : data.etat();

        if (etat == null || !ETATS_LIVRAISON.contains(etat)) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "État de livraison invalide"
            );
        }

        // La commande doit être une livraison attribuée à ce livreur
        List<String> statuts = jdbcTemplate.query(
            """
            SELECT statut FROM commandes
            WHERE id = ?
              AND livreur_id = ?
              AND mode_reception = 'LIVRAISON'
            """,
            (rs, rowNum) -> rs.getString("statut"),
            id,
            livreurId
        );

        if (statuts.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Livraison introuvable"
            );
        }

        // Une commande déjà livrée ne change plus
        if (StatutCommande.LIVREE.equals(statuts.get(0))) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cette commande est déjà livrée"
            );
        }

        // US22 : l'état n'a de sens qu'une fois la livraison prise en charge
        if (!StatutCommande.EN_LIVRAISON.equals(statuts.get(0))) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Prenez d'abord la livraison en charge"
            );
        }

        Timestamp date = jdbcTemplate.queryForObject(
            """
            UPDATE commandes
            SET etat_livraison = ?, date_etat_livraison = NOW()
            WHERE id = ?
            RETURNING date_etat_livraison
            """,
            Timestamp.class,
            etat,
            id
        );

        return Map.of(
            "message", "État de la livraison mis à jour",
            "etatLivraison", etat,
            "dateEtatLivraison", date
        );
    }

    // US24 (T41, T42) : le livreur confirme que la commande est remise
    @PutMapping("/livreur/commandes/{id}/livree")
    public Map<String, Object> confirmerLivraison(
        @PathVariable Integer id,
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        // La commande doit être une livraison attribuée à ce livreur
        List<String> statuts = jdbcTemplate.query(
            """
            SELECT statut FROM commandes
            WHERE id = ?
              AND livreur_id = ?
              AND mode_reception = 'LIVRAISON'
            """,
            (rs, rowNum) -> rs.getString("statut"),
            id,
            livreurId
        );

        if (statuts.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Livraison introuvable"
            );
        }

        String statut = statuts.get(0);

        if (StatutCommande.LIVREE.equals(statut)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cette commande est déjà livrée"
            );
        }

        // On ne peut confirmer qu'une livraison en cours (prise en charge)
        if (!StatutCommande.EN_LIVRAISON.equals(statut)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "La livraison doit d'abord être prise en charge"
            );
        }

        // T41 : statut « Livrée » ; T42 : date de livraison
        Timestamp date = jdbcTemplate.queryForObject(
            """
            UPDATE commandes
            SET statut = ?, date_livraison = NOW()
            WHERE id = ?
            RETURNING date_livraison
            """,
            Timestamp.class,
            StatutCommande.LIVREE,
            id
        );

        return Map.of(
            "message", "Livraison confirmée",
            "statut", StatutCommande.LIVREE,
            "dateLivraison", date
        );
    }

    // US22 (T35, T36) : le livreur prend en charge une livraison
    @PutMapping("/livreur/commandes/{id}/prise-en-charge")
    public Map<String, Object> prendreEnCharge(
        @PathVariable Integer id,
        HttpSession session
    ) {

        Integer livreurId = livreurConnecte(session);

        // T35 : la commande doit être une livraison attribuée à ce livreur
        List<String> statuts = jdbcTemplate.query(
            """
            SELECT statut FROM commandes
            WHERE id = ?
              AND livreur_id = ?
              AND mode_reception = 'LIVRAISON'
            """,
            (rs, rowNum) -> rs.getString("statut"),
            id,
            livreurId
        );

        if (statuts.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Cette livraison ne vous est pas attribuée"
            );
        }

        String statut = statuts.get(0);

        if (StatutCommande.EN_LIVRAISON.equals(statut)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cette livraison est déjà prise en charge"
            );
        }

        if (!StatutCommande.CONFIRMEE.equals(statut)
            && !StatutCommande.EN_PREPARATION.equals(statut)) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Cette commande ne peut plus être prise en charge"
            );
        }

        // T36 : la livraison passe « En livraison » (en cours)
        jdbcTemplate.update(
            """
            UPDATE commandes
            SET statut = ?,
                etat_livraison = 'EN_ROUTE',
                date_etat_livraison = NOW()
            WHERE id = ?
            """,
            StatutCommande.EN_LIVRAISON,
            id
        );

        return Map.of(
            "message", "Livraison prise en charge",
            "statut", StatutCommande.EN_LIVRAISON,
            "etatLivraison", "EN_ROUTE"
        );
    }
}
