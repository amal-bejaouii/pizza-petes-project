// Fichier : CommandeController.java
// Validation d'une commande (US13, US08, US09) et historique du client (US14).
// Le total est toujours recalculé ici avec les prix de la base : le site ne peut pas tricher sur le prix.
// Paquet du back-end
package com.pizzapetes.backend;

// Exécution des requêtes SQL
import org.springframework.jdbc.core.JdbcTemplate;
// Annotations web de Spring
import org.springframework.web.bind.annotation.*;
// Transactional : toutes les requêtes réussissent ensemble ou sont annulées ensemble
import org.springframework.transaction.annotation.Transactional;
// Exception qui renvoie directement un code HTTP d'erreur
import org.springframework.web.server.ResponseStatusException;
// Codes HTTP (400, 401...)
import org.springframework.http.HttpStatus;
// HashMap : objet clé/valeur modifiable
import java.util.HashMap;
// Session HTTP
import jakarta.servlet.http.HttpSession;
// BigDecimal : nombre décimal exact pour les prix (pas d'erreur d'arrondi)
import java.math.BigDecimal;
// Mode d'arrondi des prix
import java.math.RoundingMode;
// Liste
import java.util.List;
// Objet JSON clé/valeur
import java.util.Map;
// Liste modifiable
import java.util.ArrayList;
// Ensemble (valeurs sans doublon)
import java.util.Set;
// Ensemble modifiable
import java.util.HashSet;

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
    // Autorise le cookie de session
    allowCredentials = "true"
)
// Préfixe /api
@RequestMapping("/api")
// Début du contrôleur
public class CommandeController {

    // Accès à la base
    private final JdbcTemplate jdbcTemplate;

    // Constructeur : Spring injecte le JdbcTemplate
    public CommandeController(JdbcTemplate jdbcTemplate) {
        // On le garde dans l'attribut
        this.jdbcTemplate = jdbcTemplate;
    }

    // Un article contient les choix de personnalisation du client
    // record : petite classe de données ; ici une pizza du panier
    public record Article(
        // Identifiant de la pizza
        Integer id,
        // Quantité commandée
        Integer quantite,
        // Taille choisie
        String taille,
        // Pâte choisie
        String pate,
        // Liste des garnitures choisies
        List<String> garnitures
    ) {}

    // Corps complet envoyé par React lors de la validation
    public record CommandeRequest(
        // Les articles du panier
        List<Article> panier,
        // LIVRAISON ou RETRAIT
        String modeReception,
        // Adresse (seulement pour une livraison)
        String adresseLivraison,
        // Code promo saisi dans le panier (facultatif)
        String codePromo
    ) {}

    // La pâte reste dans le code ; les tailles et les garnitures
    // (noms et prix) viennent de la base de données (US28)
    // Supplément fixe pour la pâte épaisse...
    private static final BigDecimal PRIX_PATE_EPAISSE =
        // ... 1,500 DT
        new BigDecimal("1.500");

    // Pâtes acceptées...
    private static final Set<String> PATES =
        // ... fine ou épaisse
        Set.of("Fine", "Épaisse");

    // Route POST /api/commandes
    @PostMapping("/commandes")
    // Toute la commande est enregistrée en une seule transaction
    @Transactional
    // Méthode qui crée la commande
    public Map<String, Object> ajouterCommande(
        // Corps JSON converti en CommandeRequest
        @RequestBody CommandeRequest data,
        // Session du client
        HttpSession session
    ) {

        // Identifiant du client connecté...
        Integer utilisateurId =
            // ... lu dans la session
            (Integer) session.getAttribute("utilisateurId");

        // Pas connecté...
        if (utilisateurId == null) {
            // ... on lève une erreur...
            throw new ResponseStatusException(
                // ... 401
                HttpStatus.UNAUTHORIZED,
                // Message
                "Veuillez vous connecter"
            );
        }

        // Panier absent ou vide...
        if (data.panier() == null || data.panier().isEmpty()) {
            // ... erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Panier vide"
            );
        }

        // Vérification du mode de réception
        // Mode choisi par le client
        String mode = data.modeReception();

        // Le mode doit être LIVRAISON ou RETRAIT
        if (!"LIVRAISON".equals(mode) && !"RETRAIT".equals(mode)) {
            // Sinon erreur...
            throw new ResponseStatusException(
                // ... 400
                HttpStatus.BAD_REQUEST,
                // Message
                "Mode de réception invalide"
            );
        }

        // Vérification de l'adresse
        // Adresse vide par défaut (cas du retrait)
        String adresse = null;

        // Pour une livraison...
        if ("LIVRAISON".equals(mode)) {
            // ... l'adresse est lue...
            adresse = data.adresseLivraison() == null
                // ... (chaîne vide si absente)...
                ? ""
                // ... sans espaces autour
                : data.adresseLivraison().trim();

            // Adresse vide ou trop longue (255 caractères max)
            if (adresse.isEmpty() || adresse.length() > 255) {
                // Erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Adresse de livraison invalide"
                );
            }
        }

        // Total de la commande, commence à 0
        BigDecimal total = BigDecimal.ZERO;
        // Prix unitaire calculé pour chaque article
        List<BigDecimal> prixUnitaires = new ArrayList<>();
        // Garnitures de chaque article, en texte
        List<String> garnituresEnregistrees = new ArrayList<>();

        // Calcul et validation de chaque pizza
        // Parcourt chaque pizza du panier
        for (Article article : data.panier()) {

            // Article invalide si...
            if (article == null
                // ... pas d'identifiant...
                || article.id() == null
                // ... pas de quantité...
                || article.quantite() == null
                // ... quantité nulle ou négative...
                || article.quantite() <= 0
                // ... ou plus de 99
                || article.quantite() > 99) {

                // Erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Article invalide"
                );
            }

            // Validation de la taille (elle vient de la base)
            // Cherche le supplément de la taille choisie
            List<BigDecimal> tailles = jdbcTemplate.query(
                // Requête SQL avec un paramètre
                "SELECT supplement FROM tailles WHERE nom = ?",
                // Lit la colonne supplement de chaque ligne
                (rs, rowNum) -> rs.getBigDecimal("supplement"),
                // Paramètre : le nom de la taille
                article.taille()
            );

            // Taille inconnue dans la base...
            if (tailles.isEmpty()) {
                // ... erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Taille invalide"
                );
            }

            // Supplément de la taille
            BigDecimal supplementTaille = tailles.get(0);

            // Validation de la pâte
            // Pâte absente...
            if (article.pate() == null
                // ... ou non autorisée
                || !PATES.contains(article.pate())) {

                // Erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Type de pâte invalide"
                );
            }

            // Validation des garnitures
            // Garnitures choisies...
            List<String> garnitures = article.garnitures() == null
                // ... liste vide si rien n'est envoyé...
                ? List.of()
                // ... sinon la liste reçue
                : article.garnitures();

            // Plus de 10 garnitures...
            if (garnitures.size() > 10
                // ... ou une garniture en double (l'ensemble est plus petit que la liste)
                || new HashSet<>(garnitures).size() != garnitures.size()) {

                // Erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Garnitures invalides"
                );
            }

            // Le prix de chaque garniture vient de la base
            // Somme des prix des garnitures, commence à 0
            BigDecimal prixGarnitures = BigDecimal.ZERO;

            // Pour chaque garniture...
            for (String g : garnitures) {
                // ... cherche son prix
                List<BigDecimal> prix = jdbcTemplate.query(
                    // Requête SQL
                    "SELECT prix FROM garnitures WHERE nom = ?",
                    // Lit la colonne prix
                    (rs, rowNum) -> rs.getBigDecimal("prix"),
                    // Paramètre : nom de la garniture
                    g
                );

                // Garniture inconnue...
                if (prix.isEmpty()) {
                    // ... erreur...
                    throw new ResponseStatusException(
                        // ... 400
                        HttpStatus.BAD_REQUEST,
                        // Message
                        "Garnitures invalides"
                    );
                }

                // Ajoute son prix à la somme
                prixGarnitures = prixGarnitures.add(prix.get(0));
            }

            // Récupération du prix de base depuis la base de données
            // Cherche le prix de base de la pizza
            List<BigDecimal> resultats = jdbcTemplate.query(
                // Requête SQL
                "SELECT prix FROM pizzas WHERE id = ?",
                // Lit la colonne prix
                (rs, rowNum) -> rs.getBigDecimal("prix"),
                // Paramètre : identifiant de la pizza
                article.id()
            );

            // Pizza inconnue...
            if (resultats.isEmpty()) {
                // ... erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Pizza inexistante"
                );
            }

            // Prix de base de la pizza
            BigDecimal prixUnitaire = resultats.get(0);

            // Ajustement selon la taille (le supplément vient de la base)
            // + supplément de la taille
            prixUnitaire = prixUnitaire.add(supplementTaille);

            // Ajustement selon la pâte
            // Si la pâte est épaisse...
            if ("Épaisse".equals(article.pate())) {
                // ... + 1,500 DT
                prixUnitaire = prixUnitaire.add(PRIX_PATE_EPAISSE);
            }

            // + prix des garnitures...
            prixUnitaire = prixUnitaire.add(prixGarnitures)
                // ... arrondi à 3 décimales (millimes)
                .setScale(3, RoundingMode.HALF_UP);

            // Un prix nul ou négatif est refusé
            if (prixUnitaire.compareTo(BigDecimal.ZERO) <= 0) {
                // Erreur...
                throw new ResponseStatusException(
                    // ... 400
                    HttpStatus.BAD_REQUEST,
                    // Message
                    "Prix final invalide"
                );
            }

            // Garde le prix unitaire de cet article
            prixUnitaires.add(prixUnitaire);
            // Garde les garnitures sous forme de texte "A, B"
            garnituresEnregistrees.add(String.join(", ", garnitures));

            // Ajoute au total...
            total = total.add(
                // ... prix unitaire multiplié...
                prixUnitaire.multiply(
                    // ... par la quantité
                    BigDecimal.valueOf(article.quantite())
                )
            );
        }

        // Total final arrondi à 3 décimales
        total = total.setScale(3, RoundingMode.HALF_UP);

        // Code promo : le serveur recalcule lui-même la réduction (on ne fait pas confiance au navigateur)
        // Code retenu (null si aucun)
        String codePromo = null;
        // Remise en DT (0 si aucun code)
        BigDecimal remise = BigDecimal.ZERO.setScale(3);
        // Si un code a été saisi...
        if (data.codePromo() != null && !data.codePromo().isBlank()) {
            // ... on vérifie qu'il est valide (erreur 404 sinon)
            PromoController.Promo promo = PromoController.trouverPromo(jdbcTemplate, data.codePromo());
            // ... on calcule la remise sur le total recalculé (erreur 400 si minimum non atteint)
            remise = PromoController.calculerRemise(promo, total);
            // ... on garde le code
            codePromo = promo.code();
            // ... et on enlève la remise du total
            total = total.subtract(remise);
        }

        // Création de la commande
        // Insère la commande et récupère son identifiant
        Integer commandeId = jdbcTemplate.queryForObject(
            // Début du bloc SQL
            """
            -- Table des commandes
            INSERT INTO commandes
            -- Colonnes remplies...
            (utilisateur_id, montant_total, statut,
             -- ... (suite)
             mode_reception, adresse_livraison,
             -- ... code promo et remise
             code_promo, remise)
            -- Statut de départ : Confirmee
            VALUES (?, ?, 'Confirmee', ?, ?, ?, ?)
            -- PostgreSQL renvoie l’id créé
            RETURNING id
            """,
            // Type du résultat : entier
            Integer.class,
            // Client
            utilisateurId,
            // Total recalculé
            total,
            // Mode de réception
            mode,
            // Adresse (ou null pour un retrait)
            adresse,
            // Code promo (ou null)
            codePromo,
            // Remise en DT
            remise
        );

        // Enregistrement des détails et personnalisations
        // Parcourt les articles avec leur position i
        for (int i = 0; i < data.panier().size(); i++) {

            // Article numéro i
            Article article = data.panier().get(i);

            // Insère une ligne de détail
            jdbcTemplate.update(
                // Début du bloc SQL
                """
                -- Table des détails
                INSERT INTO details_commande
                -- Colonnes...
                (commande_id, pizza_id, quantite, prix_unitaire,
                 -- ... de personnalisation
                 taille, pate, garnitures)
                -- 7 paramètres
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """,
                // Commande créée juste avant
                commandeId,
                // Pizza
                article.id(),
                // Quantité
                article.quantite(),
                // Prix unitaire calculé
                prixUnitaires.get(i),
                // Taille
                article.taille(),
                // Pâte
                article.pate(),
                // Garnitures en texte
                garnituresEnregistrees.get(i)
            );
        }

        // Réponse JSON au site
        return Map.of(
            // Message de succès
            "message", "Commande confirmée avec succès",
            // Numéro de la commande
            "commandeId", commandeId,
            // Total
            "total", total,
            // Mode
            "modeReception", mode,
            // Adresse (texte vide si retrait)
            "adresseLivraison", adresse == null ? "" : adresse,
            // Code promo utilisé (texte vide si aucun)
            "codePromo", codePromo == null ? "" : codePromo,
            // Remise en DT
            "remise", remise
        );
    }

    // Historique des commandes du client connecté
    // Route GET /api/commandes/mes-commandes
    @GetMapping("/commandes/mes-commandes")
    // Méthode qui renvoie l'historique
    public List<Map<String, Object>> historiqueCommandes(
        // Session du client
        HttpSession session
    ) {

        // Identifiant du client...
        Integer utilisateurId =
            // ... lu dans la session
            (Integer) session.getAttribute("utilisateurId");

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

        // Récupérer les commandes du client, de la plus récente à la plus ancienne
        // Liste des commandes du client
        List<Map<String, Object>> commandes = jdbcTemplate.query(
            // Début du bloc SQL
            """
            -- Colonnes lues...
            SELECT id, date_commande, montant_total, statut,
                   -- ... (suite)
                   mode_reception, adresse_livraison
            -- Table des commandes
            FROM commandes
            -- Seulement celles de ce client
            WHERE utilisateur_id = ?
            -- De la plus récente à la plus ancienne
            ORDER BY date_commande DESC
            """,
            // Transforme chaque ligne SQL en objet
            (rs, rowNum) -> {
                // Nouvel objet JSON pour la commande
                Map<String, Object> commande = new HashMap<>();

                // Identifiant
                commande.put("id", rs.getInt("id"));
                // Date de la commande
                commande.put("date", rs.getTimestamp("date_commande"));
                // Montant total
                commande.put("total", rs.getBigDecimal("montant_total"));
                // Statut
                commande.put("statut", rs.getString("statut"));
                // Mode de réception
                commande.put("modeReception", rs.getString("mode_reception"));
                // Adresse
                commande.put("adresseLivraison", rs.getString("adresse_livraison"));

                // Renvoie l'objet construit
                return commande;
            },
            // Paramètre : identifiant du client
            utilisateurId
        );

        // Récupérer les détails de chaque commande
        // Pour chaque commande...
        for (Map<String, Object> commande : commandes) {

            // ... lit son identifiant
            Integer commandeId = (Integer) commande.get("id");

            // Détails de la commande
            List<Map<String, Object>> details = jdbcTemplate.query(
                // Début du bloc SQL
                """
                -- Pizza et son nom...
                SELECT dc.pizza_id, p.nom AS pizza_nom,
                       -- ... quantité et prix...
                       dc.quantite, dc.prix_unitaire,
                       -- ... personnalisation
                       dc.taille, dc.pate, dc.garnitures
                -- Table des détails (alias dc)
                FROM details_commande dc
                -- Jointure pour avoir le nom de la pizza
                JOIN pizzas p ON p.id = dc.pizza_id
                -- Seulement cette commande
                WHERE dc.commande_id = ?
                -- Dans l’ordre d’ajout
                ORDER BY dc.id
                """,
                // Transforme chaque ligne en objet
                (rs, rowNum) -> {
                    // Nouvel objet pour le détail
                    Map<String, Object> detail = new HashMap<>();

                    // Identifiant de la pizza
                    detail.put("pizzaId", rs.getInt("pizza_id"));
                    // Nom de la pizza
                    detail.put("pizzaNom", rs.getString("pizza_nom"));
                    // Quantité
                    detail.put("quantite", rs.getInt("quantite"));
                    // Prix unitaire
                    detail.put("prixUnitaire", rs.getBigDecimal("prix_unitaire"));
                    // Taille
                    detail.put("taille", rs.getString("taille"));
                    // Pâte
                    detail.put("pate", rs.getString("pate"));
                    // Garnitures
                    detail.put("garnitures", rs.getString("garnitures"));

                    // Renvoie l'objet
                    return detail;
                },
                // Paramètre : identifiant de la commande
                commandeId
            );

            // Ajoute les détails dans la commande
            commande.put("details", details);
        }

        // Renvoie la liste complète en JSON
        return commandes;
    }
}