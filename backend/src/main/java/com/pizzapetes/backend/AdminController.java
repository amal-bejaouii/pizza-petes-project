package com.pizzapetes.backend;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.util.List;
import java.util.Map;
import java.util.Set;

// US26 : gestion des comptes clients et livreurs par l'administrateur
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api/admin")
public class AdminController {

    private final JdbcTemplate jdbcTemplate;

    // Rôles que l'administrateur peut gérer (jamais les comptes ADMIN)
    private static final Set<String> ROLES_GERES = Set.of("CLIENT", "LIVREUR");

    public AdminController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public record UtilisateurRequest(
        String nom,
        String prenom,
        String username,
        String telephone,
        String role
    ) {}

    // Seul un administrateur connecté peut gérer les comptes
    private void verifierAdmin(HttpSession session) {
        if (!"ADMIN".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Accès réservé aux administrateurs"
            );
        }
    }

    // Rôle du compte (un compte sans rôle est un client)
    private String roleDuCompte(Integer id) {
        List<String> roles = jdbcTemplate.query(
            """
            SELECT UPPER(COALESCE(role, 'CLIENT')) AS role
            FROM utilisateurs WHERE id = ?
            """,
            (rs, rowNum) -> rs.getString("role"),
            id
        );

        if (roles.isEmpty() || !ROLES_GERES.contains(roles.get(0))) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND,
                "Compte introuvable"
            );
        }

        return roles.get(0);
    }

    // T43 : liste des comptes clients et livreurs
    @GetMapping("/utilisateurs")
    public List<Map<String, Object>> listeUtilisateurs(HttpSession session) {

        verifierAdmin(session);

        return jdbcTemplate.queryForList(
            """
            SELECT id, nom, prenom, username, telephone,
                   UPPER(COALESCE(role, 'CLIENT')) AS role
            FROM utilisateurs
            WHERE UPPER(COALESCE(role, 'CLIENT')) IN ('CLIENT', 'LIVREUR')
            ORDER BY UPPER(COALESCE(role, 'CLIENT')), nom, prenom
            """
        );
    }

    // T44 : modifier un compte
    @PutMapping("/utilisateurs/{id}")
    public Map<String, Object> modifierUtilisateur(
        @PathVariable Integer id,
        @RequestBody UtilisateurRequest data,
        HttpSession session
    ) {

        verifierAdmin(session);
        roleDuCompte(id);

        if (data == null
            || estVide(data.nom())
            || estVide(data.prenom())
            || estVide(data.username())
            || estVide(data.telephone())) {

            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Tous les champs sont obligatoires"
            );
        }

        String telephone = data.telephone().replaceAll("[^0-9+]", "");

        if (telephone.length() < 8) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Numéro de téléphone invalide"
            );
        }

        String role = data.role() == null
            ? ""
            : data.role().trim().toUpperCase();

        if (!ROLES_GERES.contains(role)) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Rôle invalide"
            );
        }

        try {
            jdbcTemplate.update(
                """
                UPDATE utilisateurs
                SET nom = ?, prenom = ?, username = ?, telephone = ?, role = ?
                WHERE id = ?
                """,
                data.nom().trim(),
                data.prenom().trim(),
                data.username().trim(),
                telephone,
                role,
                id
            );
        } catch (DuplicateKeyException e) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Ce nom d'utilisateur ou ce téléphone est déjà utilisé"
            );
        }

        return jdbcTemplate.queryForMap(
            """
            SELECT id, nom, prenom, username, telephone,
                   UPPER(COALESCE(role, 'CLIENT')) AS role
            FROM utilisateurs WHERE id = ?
            """,
            id
        );
    }

    // T45 : supprimer un compte
    @DeleteMapping("/utilisateurs/{id}")
    @Transactional
    public Map<String, Object> supprimerUtilisateur(
        @PathVariable Integer id,
        HttpSession session
    ) {

        verifierAdmin(session);
        String role = roleDuCompte(id);

        // Un client qui a des commandes garde son compte (historique)
        if ("CLIENT".equals(role)) {
            Integer commandes = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM commandes WHERE utilisateur_id = ?",
                Integer.class,
                id
            );

            if (commandes != null && commandes > 0) {
                throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Ce client a des commandes : son compte ne peut pas être supprimé"
                );
            }
        }

        // Un livreur avec une livraison en cours ne peut pas être supprimé
        if ("LIVREUR".equals(role)) {
            Integer enCours = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*) FROM commandes
                WHERE livreur_id = ? AND statut NOT IN (?, ?)
                """,
                Integer.class,
                id,
                StatutCommande.LIVREE,
                StatutCommande.ANNULEE
            );

            if (enCours != null && enCours > 0) {
                throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Ce livreur a des livraisons en cours : réaffectez-les d'abord"
                );
            }
        }

        try {
            jdbcTemplate.update(
                "DELETE FROM favoris WHERE utilisateur_id = ?",
                id
            );

            jdbcTemplate.update(
                "DELETE FROM utilisateurs WHERE id = ?",
                id
            );
        } catch (DataIntegrityViolationException e) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "Ce compte est encore utilisé : suppression impossible"
            );
        }

        return Map.of("message", "Compte supprimé");
    }

    private static boolean estVide(String valeur) {
        return valeur == null || valeur.isBlank();
    }
}
