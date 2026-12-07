package com.pizzapetes.backend;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

import jakarta.servlet.http.HttpSession;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.ArrayList;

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

    public record Article(Integer id, Integer quantite) {}

    public record CommandeRequest(
            List<Article> panier,
            String modeReception,
            String adresseLivraison) {}

    @PostMapping("/commandes")
    @Transactional
    public Map<String, Object> ajouterCommande(
            @RequestBody CommandeRequest data,
            HttpSession session) {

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

        String mode = data.modeReception();

        if (!"LIVRAISON".equals(mode) && !"RETRAIT".equals(mode)) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Mode de reception invalide"
            );
        }

        // L'adresse n'est conservee que pour une livraison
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

            List<BigDecimal> prix = jdbcTemplate.query(
                "SELECT prix FROM pizzas WHERE id = ?",
                (rs, rowNum) -> rs.getBigDecimal("prix"),
                article.id()
            );

            if (prix.isEmpty()) {
                throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Pizza inexistante"
                );
            }

            BigDecimal prixUnitaire = prix.get(0);

            prixUnitaires.add(prixUnitaire);

            total = total.add(
                prixUnitaire.multiply(
                    BigDecimal.valueOf(article.quantite())
                )
            );
        }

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

        for (int i = 0; i < data.panier().size(); i++) {

            Article article = data.panier().get(i);

            jdbcTemplate.update(
                """
                INSERT INTO details_commande
                (commande_id, pizza_id, quantite, prix_unitaire)
                VALUES (?, ?, ?, ?)
                """,
                commandeId,
                article.id(),
                article.quantite(),
                prixUnitaires.get(i)
            );
        }

        return Map.of(
            "message", "Commande confirmee avec succes",
            "commandeId", commandeId,
            "total", total,
            "modeReception", mode,
            "adresseLivraison", adresse == null ? "" : adresse
        );
    }
}