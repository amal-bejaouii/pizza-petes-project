
package com.pizzapetes.backend;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import java.util.HashMap;
import jakarta.servlet.http.HttpSession;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.Map;
import java.util.ArrayList;
import java.util.Set;
import java.util.HashSet;

@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api")
public class CommandeController {

    private final JdbcTemplate jdbcTemplate;

    public CommandeController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // Un article contient les choix de personnalisation du client
    public record Article(
        Integer id,
        Integer quantite,
        String taille,
        String pate,
        List<String> garnitures
    ) {}

    public record CommandeRequest(
        List<Article> panier,
        String modeReception,
        String adresseLivraison
    ) {}

    // Tarifs de personnalisation
    private static final BigDecimal PRIX_PETITE =
        new BigDecimal("-2.000");

    private static final BigDecimal PRIX_GRANDE =
        new BigDecimal("4.000");

    private static final BigDecimal PRIX_PATE_EPAISSE=
        new BigDecimal("1.500");

    private static final BigDecimal PRIX_GARNITURE =
        new BigDecimal("1.500");

    private static final Set<String> TAILLES =
        Set.of("Petite", "Moyenne", "Grande");

    private static final Set<String> PATES =
        Set.of("Fine", "Épaisse");

    // À adapter si les choix de garnitures du Frontend sont différents
    private static final Set<String> GARNITURES_AUTORISEES =
        Set.of(
            "Champignons",
            "Olives",
            "Poivrons",
            "Oignons",
            "Mozzarella",
            "Jambon de dinde",
            "Poulet",
            "Thon"
        );

    @PostMapping("/commandes")
    @Transactional
    public Map<String, Object> ajouterCommande(
        @RequestBody CommandeRequest data,
        HttpSession session
    ) {

        Integer utilisateurId =
            (Integer) session.getAttribute("utilisateurId");

        if (utilisateurId == null) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Veuillez vous connecter"
            );
        }

        if (data.panier() == null || data.panier().isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Panier vide"
            );
        }

        // Vérification du mode de réception
        String mode = data.modeReception();

        if (!"LIVRAISON".equals(mode) && !"RETRAIT".equals(mode)) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Mode de réception invalide"
            );
        }

        // Vérification de l'adresse
        String adresse = null;

        if ("LIVRAISON".equals(mode)) {
            adresse = data.adresseLivraison() == null
                ? ""
                : data.adresseLivraison().trim();

            if (adresse.isEmpty() || adresse.length() > 255) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Adresse de livraison invalide"
                );
            }
        }

        BigDecimal total = BigDecimal.ZERO;
        List<BigDecimal> prixUnitaires = new ArrayList<>();
        List<String> garnituresEnregistrees = new ArrayList<>();

        // Calcul et validation de chaque pizza
        for (Article article : data.panier()) {

            if (article == null
                || article.id() == null
                || article.quantite() == null
                || article.quantite() <= 0
                || article.quantite() > 99) {

                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Article invalide"
                );
            }

            // Validation de la taille
            if (article.taille() == null
                || !TAILLES.contains(article.taille())) {

                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Taille invalide"
                );
            }

            // Validation de la pâte
            if (article.pate() == null
                || !PATES.contains(article.pate())) {

                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Type de pâte invalide"
                );
            }

            // Validation des garnitures
            List<String> garnitures = article.garnitures() == null
                ? List.of()
                : article.garnitures();

            if (garnitures.size() > 10
                || garnitures.stream().anyMatch(
                    g -> g == null || !GARNITURES_AUTORISEES.contains(g)
                )
                || new HashSet<>(garnitures).size() != garnitures.size()) {

                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Garnitures invalides"
                );
            }

            // Récupération du prix de base depuis la base de données
            List<BigDecimal> resultats = jdbcTemplate.query(
                "SELECT prix FROM pizzas WHERE id = ?",
                (rs, rowNum) -> rs.getBigDecimal("prix"),
                article.id()
            );

            if (resultats.isEmpty()) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Pizza inexistante"
                );
            }

            BigDecimal prixUnitaire = resultats.get(0);

            // Ajustement selon la taille
            if ("Petite".equals(article.taille())) {
                prixUnitaire = prixUnitaire.add(PRIX_PETITE);
            } else if ("Grande".equals(article.taille())) {
                prixUnitaire = prixUnitaire.add(PRIX_GRANDE);
            }

            // Ajustement selon la pâte
            if ("Épaisse".equals(article.pate())) {
            prixUnitaire = prixUnitaire.add(PRIX_PATE_EPAISSE);}

            // Chaque garniture supplémentaire coûte 1.500 DT
            BigDecimal prixGarnitures = PRIX_GARNITURE.multiply(
                BigDecimal.valueOf(garnitures.size())
            );

            prixUnitaire = prixUnitaire.add(prixGarnitures)
                .setScale(3, RoundingMode.HALF_UP);

            if (prixUnitaire.compareTo(BigDecimal.ZERO) <= 0) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Prix final invalide"
                );
            }

            prixUnitaires.add(prixUnitaire);
            garnituresEnregistrees.add(String.join(", ", garnitures));

            total = total.add(
                prixUnitaire.multiply(
                    BigDecimal.valueOf(article.quantite())
                )
            );
        }

        total = total.setScale(3, RoundingMode.HALF_UP);

        // Création de la commande
        Integer commandeId = jdbcTemplate.queryForObject(
            """
            INSERT INTO commandes
            (utilisateur_id, montant_total, statut,
             mode_reception, adresse_livraison)
            VALUES (?, ?, 'Confirmee', ?, ?)
            RETURNING id
            """,
            Integer.class,
            utilisateurId,
            total,
            mode,
            adresse
        );

        // Enregistrement des détails et personnalisations
        for (int i = 0; i < data.panier().size(); i++) {

            Article article = data.panier().get(i);

            jdbcTemplate.update(
                """
                INSERT INTO details_commande
                (commande_id, pizza_id, quantite, prix_unitaire,
                 taille, pate, garnitures)
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                commandeId,
                article.id(),
                article.quantite(),
                prixUnitaires.get(i),
                article.taille(),
                article.pate(),
                garnituresEnregistrees.get(i)
            );
        }

        return Map.of(
            "message", "Commande confirmée avec succès",
            "commandeId", commandeId,
            "total", total,
            "modeReception", mode,
            "adresseLivraison", adresse == null ? "" : adresse
        );
    }
    // Historique des commandes du client connecté
@GetMapping("/commandes/mes-commandes")
public List<Map<String, Object>> historiqueCommandes(
    HttpSession session
) {

    Integer utilisateurId =
        (Integer) session.getAttribute("utilisateurId");

    if (utilisateurId == null) {
        throw new ResponseStatusException(
            HttpStatus.UNAUTHORIZED,
            "Veuillez vous connecter"
        );
    }

    // Récupérer les commandes du client, de la plus récente à la plus ancienne
    List<Map<String, Object>> commandes = jdbcTemplate.query(
        """
        SELECT id, date_command, montant_total, statut,
               mode_reception, adresse_livraison
        FROM commandes
        WHERE utilisateur_id = ?
        ORDER BY date_command DESC
        """,
        (rs, rowNum) -> {
            Map<String, Object> commande = new HashMap<>();

            commande.put("id", rs.getInt("id"));
            commande.put("date", rs.getTimestamp("date_command"));
            commande.put("total", rs.getBigDecimal("montant_total"));
            commande.put("statut", rs.getString("statut"));
            commande.put("modeReception", rs.getString("mode_reception"));
            commande.put("adresseLivraison", rs.getString("adresse_livraison"));

            return commande;
        },
        utilisateurId
    );

    // Récupérer les détails de chaque commande
    for (Map<String, Object> commande : commandes) {

        Integer commandeId = (Integer) commande.get("id");

        List<Map<String, Object>> details = jdbcTemplate.query(
            """
            SELECT dc.pizza_id, p.nom AS pizza_nom,
                   dc.quantite, dc.prix_unitaire,
                   dc.taille, dc.pate, dc.garnitures
            FROM details_commande dc
            JOIN pizzas p ON p.id = dc.pizza_id
            WHERE dc.commande_id = ?
            ORDER BY dc.id
            """,
            (rs, rowNum) -> {
                Map<String, Object> detail = new HashMap<>();

                detail.put("pizzaId", rs.getInt("pizza_id"));
                detail.put("pizzaNom", rs.getString("pizza_nom"));
                detail.put("quantite", rs.getInt("quantite"));
                detail.put("prixUnitaire", rs.getBigDecimal("prix_unitaire"));
                detail.put("taille", rs.getString("taille"));
                detail.put("pate", rs.getString("pate"));
                detail.put("garnitures", rs.getString("garnitures"));

                return detail;
            },
            commandeId
        );

        commande.put("details", details);
    }

    return commandes;
}
}