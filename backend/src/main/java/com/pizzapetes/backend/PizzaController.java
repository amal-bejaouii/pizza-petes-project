package com.pizzapetes.backend;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@RestController
@CrossOrigin(origins = {"http://localhost:5173", "http://localhost:5174"}, allowCredentials = "true")
@RequestMapping("/api")
public class PizzaController {

    private final JdbcTemplate jdbcTemplate;

    public PizzaController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // Les données envoyées par le frontend
    public record PizzaRequest(
        String nom,
        String description,
        BigDecimal prix
    ) {}

    // Seul l'admin connecté peut modifier les pizzas
    private void verifierAdmin(HttpSession session) {
        if (!"ADMIN".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED, "Accès réservé aux administrateurs");
        }
    }

    // Le nom est obligatoire et le prix doit être supérieur à 0
    private void verifier(PizzaRequest data) {
        if (data.nom() == null || data.nom().isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Le nom est obligatoire");
        }
        if (data.prix() == null || data.prix().compareTo(BigDecimal.ZERO) <= 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Le prix doit être supérieur à 0");
        }
    }

    // Lire une pizza par son id (404 si elle n'existe pas)
    private Map<String, Object> lirePizza(Integer id) {
        List<Map<String, Object>> pizzas = jdbcTemplate.queryForList(
            "SELECT id, nom, description, prix FROM pizzas WHERE id = ?", id);

        if (pizzas.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND, "Pizza introuvable");
        }
        return pizzas.get(0);
    }

    // La liste des pizzas (le menu et la page admin l'utilisent)
    @GetMapping("/pizzas")
    public List<Map<String, Object>> liste() {
        return jdbcTemplate.queryForList(
            "SELECT id, nom, description, prix FROM pizzas ORDER BY id");
    }

    // T46 : ajouter une pizza
    @PostMapping("/admin/pizzas")
    public Map<String, Object> ajouter(
        @RequestBody PizzaRequest data,
        HttpSession session
    ) {
        verifierAdmin(session);
        verifier(data);

        Integer id = jdbcTemplate.queryForObject(
            "INSERT INTO pizzas (nom, description, prix) VALUES (?, ?, ?) RETURNING id",
            Integer.class,
            data.nom().trim(),
            data.description() == null ? "" : data.description().trim(),
            data.prix()
        );

        return lirePizza(id);
    }

    // T47 : modifier une pizza
    @PutMapping("/admin/pizzas/{id}")
    public Map<String, Object> modifier(
        @PathVariable Integer id,
        @RequestBody PizzaRequest data,
        HttpSession session
    ) {
        verifierAdmin(session);
        lirePizza(id);
        verifier(data);

        jdbcTemplate.update(
            "UPDATE pizzas SET nom = ?, description = ?, prix = ? WHERE id = ?",
            data.nom().trim(),
            data.description() == null ? "" : data.description().trim(),
            data.prix(),
            id
        );

        return lirePizza(id);
    }

    // T48 : supprimer une pizza
    @DeleteMapping("/admin/pizzas/{id}")
    @Transactional
    public Map<String, String> supprimer(
        @PathVariable Integer id,
        HttpSession session
    ) {
        verifierAdmin(session);
        lirePizza(id);

        // Une pizza déjà commandée reste dans l'historique des clients
        Integer commandes = jdbcTemplate.queryForObject(
            "SELECT COUNT(*) FROM details_commande WHERE pizza_id = ?",
            Integer.class, id);

        if (commandes != null && commandes > 0) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                "Suppression impossible : cette pizza figure dans des commandes");
        }

        jdbcTemplate.update("DELETE FROM favoris WHERE pizza_id = ?", id);
        jdbcTemplate.update("DELETE FROM pizzas WHERE id = ?", id);

        return Map.of("message", "Pizza supprimée");
    }
}