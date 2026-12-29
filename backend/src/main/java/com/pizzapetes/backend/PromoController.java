// Fichier : PromoController.java
// Code promo : vérification d'un code saisi dans le panier (site et mobile).
// La réduction finale est recalculée par le serveur au moment de la commande (CommandeController).
package com.pizzapetes.backend;

// Accès à la base avec des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations des routes REST
import org.springframework.web.bind.annotation.*;
// Erreur HTTP avec un code et un message
import org.springframework.web.server.ResponseStatusException;
// Codes HTTP (400, 401, 404...)
import org.springframework.http.HttpStatus;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;
// Nombres décimaux exacts pour l'argent
import java.math.BigDecimal;
// Arrondi des prix
import java.math.RoundingMode;
// Listes et dictionnaires
import java.util.List;
import java.util.Map;

// Classe qui répond en JSON
@RestController
// Autorise le site (5173) et le mobile web (5174) (le token JWT est envoyé dans l'en-tête Authorization)
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
// Toutes les routes commencent par /api
@RequestMapping("/api")
public class PromoController {

    // Outil Spring pour exécuter le SQL
    private final JdbcTemplate jdbcTemplate;

    // Spring donne le JdbcTemplate au constructeur
    public PromoController(JdbcTemplate jdbcTemplate) {
        // On le garde dans la classe
        this.jdbcTemplate = jdbcTemplate;
    }

    // Données envoyées par le panier : le code et le sous-total affiché
    public record VerificationRequest(String code, BigDecimal sousTotal) {}

    // Résultat d'un code promo valide
    public record Promo(String code, int pourcentage, BigDecimal minimum) {}

    // Cherche un code promo valide (actif et pas expiré) ; lance une erreur sinon.
    // Méthode statique : CommandeController l'utilise aussi, pour avoir la même règle partout.
    public static Promo trouverPromo(JdbcTemplate jdbc, String codeSaisi) {
        // Code vide : erreur 400
        if (codeSaisi == null || codeSaisi.isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Code promo vide");
        }

        // Code en majuscules, sans espaces autour (« pizza10 » = « PIZZA10 »)
        String code = codeSaisi.trim().toUpperCase();

        // Cherche le code dans la base
        List<Promo> resultats = jdbc.query(
            """
            -- Code, pourcentage et montant minimum de la commande
            SELECT code, pourcentage, minimum
            FROM codes_promo
            -- Le code doit exister et être actif...
            WHERE code = ? AND actif = TRUE
            -- ... et sa date de fin, s'il y en a une, ne doit pas être passée
              AND (date_fin IS NULL OR date_fin >= CURRENT_DATE)
            """,
            // Transforme chaque ligne en objet Promo
            (rs, i) -> new Promo(rs.getString("code"), rs.getInt("pourcentage"), rs.getBigDecimal("minimum")),
            // Paramètre ? : le code (protégé contre l'injection SQL)
            code
        );

        // Aucun résultat : code inconnu, désactivé ou expiré
        if (resultats.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Code promo invalide ou expiré");
        }

        // Le code trouvé
        return resultats.get(0);
    }

    // Calcule la remise (en DT) d'un code sur un montant ; erreur si le minimum n'est pas atteint
    public static BigDecimal calculerRemise(Promo promo, BigDecimal montant) {
        // Montant trop petit pour ce code : erreur 400
        if (montant.compareTo(promo.minimum()) < 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Ce code demande une commande d'au moins "
                    + promo.minimum().setScale(3, RoundingMode.HALF_UP) + " DT"
            );
        }
        // Remise = montant × pourcentage ÷ 100, arrondie au millime
        return montant
            .multiply(BigDecimal.valueOf(promo.pourcentage()))
            .divide(BigDecimal.valueOf(100), 3, RoundingMode.HALF_UP);
    }

    // Route POST /api/promo/verifier : le panier vérifie un code avant la commande
    @PostMapping("/promo/verifier")
    public Map<String, Object> verifier(@RequestBody VerificationRequest data, HttpServletRequest requete) {
        // Réservé aux clients connectés (évite d'essayer des codes au hasard sans compte)
        if (requete.getAttribute("utilisateurId") == null) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Veuillez vous connecter");
        }

        // Sous-total envoyé par le panier (0 s'il manque ou s'il est négatif)
        BigDecimal sousTotal = data.sousTotal() == null || data.sousTotal().signum() < 0
            ? BigDecimal.ZERO
            : data.sousTotal().setScale(3, RoundingMode.HALF_UP);

        // Cherche le code (erreur 404 s'il n'est pas valide)
        Promo promo = trouverPromo(jdbcTemplate, data.code());
        // Calcule la remise (erreur 400 si le minimum n'est pas atteint)
        BigDecimal remise = calculerRemise(promo, sousTotal);

        // Réponse JSON : le panier affiche la remise et le nouveau total
        return Map.of(
            // Code reconnu (en majuscules)
            "code", promo.code(),
            // Pourcentage de réduction
            "pourcentage", promo.pourcentage(),
            // Montant minimum de la commande pour ce code
            "minimum", promo.minimum(),
            // Remise en DT
            "remise", remise,
            // Total après la remise
            "totalApres", sousTotal.subtract(remise),
            // Message pour le client
            "message", "Code " + promo.code() + " appliqué : -" + promo.pourcentage() + " %"
        );
    }

    // Code offert aux nouveaux clients après l'inscription
    private static final String CODE_BIENVENUE = "BIENVENUE15";

    // Route GET /api/promo/bienvenue : code donné dans le message de bienvenue (site et mobile)
    // Accessible sans connexion : le message s'affiche juste après la création du compte
    @GetMapping("/promo/bienvenue")
    public Map<String, Object> bienvenue() {
        // Le code doit être valide (erreur 404 s'il est désactivé ou expiré)
        Promo promo = trouverPromo(jdbcTemplate, CODE_BIENVENUE);
        // Réponse : code, pourcentage et minimum
        return Map.of(
            "code", promo.code(),
            "pourcentage", promo.pourcentage(),
            "minimum", promo.minimum()
        );
    }

    // Route GET /api/promo/mes-codes : codes valides affichés dans l'espace personnel du client
    @GetMapping("/promo/mes-codes")
    public List<Map<String, Object>> mesCodes(HttpServletRequest requete) {
        // Réservé aux clients connectés
        if (requete.getAttribute("utilisateurId") == null) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Veuillez vous connecter");
        }
        // Liste des codes actifs et pas expirés
        return jdbcTemplate.queryForList(
            """
            -- Code, réduction, minimum et date de fin (en texte AAAA-MM-JJ)
            SELECT code, pourcentage, minimum, date_fin::text AS date_fin
            FROM codes_promo
            -- Seulement les codes actifs et pas expirés
            WHERE actif = TRUE
              AND (date_fin IS NULL OR date_fin >= CURRENT_DATE)
            -- Les plus grosses réductions d'abord
            ORDER BY pourcentage DESC
            """
        );
    }
}
