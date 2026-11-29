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

        String email = data.get("email");
        String password = data.get("password");

        if (email == null || password == null) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Champs obligatoires")
            );
        }

        String sql = """
            SELECT id, nom, prenom, email
            FROM utilisateurs
            WHERE email = ?
            AND password_hash = crypt(?, password_hash)
            """;

        List<Map<String, Object>> users =
            jdbcTemplate.queryForList(sql, email, password);

        if (users.isEmpty()) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Email ou mot de passe incorrect")
            );
        }

        return ResponseEntity.ok(users.get(0));
    }
}