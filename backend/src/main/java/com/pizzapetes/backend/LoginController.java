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
            SELECT id, nom, prenom, username, telephone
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
    
    // Inscription d'un nouvel utilisateur
    @PostMapping("/signup")
    public ResponseEntity<?> signup(
            @RequestBody Map<String, String> data) {

        // Recuperer les informations envoyees par React
        String nom = data.get("nom");
        String prenom = data.get("prenom");
        String username = data.get("username");
        String telephone = data.get("telephone");
        String password = data.get("password");

        // Verifier que tous les champs sont remplis
        if (nom == null || prenom == null || username == null
                || telephone == null || password == null
                || nom.isBlank() || prenom.isBlank()
                || username.isBlank() || telephone.isBlank()
                || password.isBlank()) {

            return ResponseEntity.badRequest().body(
                Map.of("message", "Tous les champs sont obligatoires")
            );
        }

        // Nettoyer le numero de telephone
        String telephoneNettoye = telephone.replaceAll("[^0-9+]", "");

        // Verifier que le numero contient exactement 8 chiffres
        if (!telephoneNettoye.matches("[0-9]{8}")) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Numero de telephone invalide")
            );
        }

        // Verifier si le username ou le telephone existe deja
        String checkSql = """
            SELECT COUNT(*)
            FROM utilisateurs
            WHERE username = ? OR telephone = ?
            """;

        Integer count = jdbcTemplate.queryForObject(
            checkSql, Integer.class, username.trim(), telephoneNettoye
        );

        if (count != null && count > 0) {
            return ResponseEntity.status(409).body(
                Map.of("message", "Username ou numero de telephone deja utilise")
            );
        }

        // Enregistrer l'utilisateur avec un mot de passe crypte
        String insertSql = """
            INSERT INTO utilisateurs
            (nom, prenom, username, telephone, password_hash)
            VALUES (?, ?, ?, ?, crypt(?, gen_salt('bf')))
            """;

        jdbcTemplate.update(
            insertSql,
            nom.trim(),
            prenom.trim(),
            username.trim(),
            telephoneNettoye,
            password
        );

        return ResponseEntity.ok(
            Map.of("message", "Inscription reussie")
        );
    }

}