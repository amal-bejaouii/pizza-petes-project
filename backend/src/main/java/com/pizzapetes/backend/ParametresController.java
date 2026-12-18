package com.pizzapetes.backend;

import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import jakarta.servlet.http.HttpSession;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

@RestController
@CrossOrigin(origins = {"http://localhost:5173", "http://localhost:5174"}, allowCredentials = "true")
@RequestMapping("/api")
public class ParametresController {

    private final JdbcTemplate jdbcTemplate;

    public ParametresController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public record GarnitureRequest(String nom, BigDecimal prix) {}

    public record TailleRequest(String nom, BigDecimal supplement) {}

    private void verifierAdmin(HttpSession session) {
        if (!"ADMIN".equals(session.getAttribute("role"))) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED, "Accès réservé aux administrateurs");
        }
    }

    // ===================== GARNITURES (T51) =====================

    private void verifierGarniture(GarnitureRequest data) {
        if (data.nom() == null || data.nom().isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Le nom est obligatoire");
        }
        if (data.prix() == null || data.prix().compareTo(BigDecimal.ZERO) < 0) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Le prix ne peut pas être négatif");
        }
    }

    private Map<String, Object> lireGarniture(Integer id) {
        List<Map<String, Object>> liste = jdbcTemplate.queryForList(
            "SELECT id, nom, prix FROM garnitures WHERE id = ?", id);

        if (liste.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND, "Garniture introuvable");
        }
        return liste.get(0);
    }

    @GetMapping("/garnitures")
    public List<Map<String, Object>> garnitures() {
        return jdbcTemplate.queryForList(
            "SELECT id, nom, prix FROM garnitures ORDER BY id");
    }

    @PostMapping("/admin/garnitures")
    public Map<String, Object> ajouterGarniture(
        @RequestBody GarnitureRequest data, HttpSession session) {

        verifierAdmin(session);
        verifierGarniture(data);

        try {
            Integer id = jdbcTemplate.queryForObject(
                "INSERT INTO garnitures (nom, prix) VALUES (?, ?) RETURNING id",
                Integer.class, data.nom().trim(), data.prix());
            return lireGarniture(id);
        } catch (DuplicateKeyException e) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT, "Cette garniture existe déjà");
        }
    }

    @PutMapping("/admin/garnitures/{id}")
    public Map<String, Object> modifierGarniture(
        @PathVariable Integer id,
        @RequestBody GarnitureRequest data, HttpSession session) {

        verifierAdmin(session);
        lireGarniture(id);
        verifierGarniture(data);

        try {
            jdbcTemplate.update(
                "UPDATE garnitures SET nom = ?, prix = ? WHERE id = ?",
                data.nom().trim(), data.prix(), id);
        } catch (DuplicateKeyException e) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT, "Cette garniture existe déjà");
        }
        return lireGarniture(id);
    }

    @DeleteMapping("/admin/garnitures/{id}")
    public Map<String, String> supprimerGarniture(
        @PathVariable Integer id, HttpSession session) {

        verifierAdmin(session);
        lireGarniture(id);
        jdbcTemplate.update("DELETE FROM garnitures WHERE id = ?", id);
        return Map.of("message", "Garniture supprimée");
    }

    // ======================= TAILLES (T50) =======================

    // Le supplément peut être négatif (Petite = -2)
    private void verifierTaille(TailleRequest data) {
        if (data.nom() == null || data.nom().isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Le nom est obligatoire");
        }
        if (data.supplement() == null) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST, "Le supplément est obligatoire");
        }
    }

    private Map<String, Object> lireTaille(Integer id) {
        List<Map<String, Object>> liste = jdbcTemplate.queryForList(
            "SELECT id, nom, supplement FROM tailles WHERE id = ?", id);

        if (liste.isEmpty()) {
            throw new ResponseStatusException(
                HttpStatus.NOT_FOUND, "Taille introuvable");
        }
        return liste.get(0);
    }

    @GetMapping("/tailles")
    public List<Map<String, Object>> tailles() {
        return jdbcTemplate.queryForList(
            "SELECT id, nom, supplement FROM tailles ORDER BY id");
    }

    @PostMapping("/admin/tailles")
    public Map<String, Object> ajouterTaille(
        @RequestBody TailleRequest data, HttpSession session) {

        verifierAdmin(session);
        verifierTaille(data);

        try {
            Integer id = jdbcTemplate.queryForObject(
                "INSERT INTO tailles (nom, supplement) VALUES (?, ?) RETURNING id",
                Integer.class, data.nom().trim(), data.supplement());
            return lireTaille(id);
        } catch (DuplicateKeyException e) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT, "Cette taille existe déjà");
        }
    }

    @PutMapping("/admin/tailles/{id}")
    public Map<String, Object> modifierTaille(
        @PathVariable Integer id,
        @RequestBody TailleRequest data, HttpSession session) {

        verifierAdmin(session);
        lireTaille(id);
        verifierTaille(data);

        try {
            jdbcTemplate.update(
                "UPDATE tailles SET nom = ?, supplement = ? WHERE id = ?",
                data.nom().trim(), data.supplement(), id);
        } catch (DuplicateKeyException e) {
            throw new ResponseStatusException(
                HttpStatus.CONFLICT, "Cette taille existe déjà");
        }
        return lireTaille(id);
    }

    @DeleteMapping("/admin/tailles/{id}")
    public Map<String, String> supprimerTaille(
        @PathVariable Integer id, HttpSession session) {

        verifierAdmin(session);
        lireTaille(id);
        jdbcTemplate.update("DELETE FROM tailles WHERE id = ?", id);
        return Map.of("message", "Taille supprimée");
    }

}