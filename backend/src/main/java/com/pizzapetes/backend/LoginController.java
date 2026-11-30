package com.pizzapetes.backend;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import java.util.Map;
import java.util.List;

@RestController
@CrossOrigin(origins = {
    "http://localhost:5173",
    "http://localhost:5174"
})
@RequestMapping("/api")
public class LoginController {

    private final JdbcTemplate jdbcTemplate;

    public LoginController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(
            @RequestBody Map<String, String> data) {

        String telephone = data.get("telephone");
        String password = data.get("password");

        if (telephone == null || password == null) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Champs obligatoires")
            );
        }

        // On garde seulement les chiffres et le "+" (enleve espaces, tirets...)
        String telephoneNettoye = telephone.replaceAll("[^0-9+]", "");

        if (telephoneNettoye.length() < 8) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Numero de telephone invalide")
            );
        }

        // Meme nettoyage cote base de donnees pour comparer correctement
        String sql = """
            SELECT id, nom, prenom, telephone, email
            FROM utilisateurs
            WHERE regexp_replace(telephone, '[^0-9+]', '', 'g') = ?
            AND password_hash = crypt(?, password_hash)
            """;

        List<Map<String, Object>> users =
            jdbcTemplate.queryForList(sql, telephoneNettoye, password);

        if (users.isEmpty()) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Numero de telephone ou mot de passe incorrect")
            );
        }

        return ResponseEntity.ok(users.get(0));
    }
}