
package com.pizzapetes.backend;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import jakarta.servlet.http.HttpSession;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
public class RoleController {

    private final JdbcTemplate jdbcTemplate;

    public RoleController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    // Connexion commune Livreur / Administrateur
    private ResponseEntity<?> connecter(
            Map<String, String> data,
            HttpSession session,
            String roleAttendu) {

        String telephone = data.get("telephone");
        String password = data.get("password");

        if (telephone == null || password == null
                || telephone.isBlank() || password.isBlank()) {

            return ResponseEntity.badRequest().body(
                Map.of("message", "Tous les champs sont obligatoires")
            );
        }

        String telephoneNettoye =
            telephone.replaceAll("[^0-9+]", "");

        String sql = """
            SELECT id, nom, prenom, username, telephone, role
            FROM utilisateurs
            WHERE regexp_replace(telephone, '[^0-9+]', '', 'g') = ?
            AND password_hash = crypt(?, password_hash)
            AND UPPER(role) = ?
            """;

        List<Map<String, Object>> users =
            jdbcTemplate.queryForList(
                sql,
                telephoneNettoye,
                password,
                roleAttendu
            );

        if (users.isEmpty()) {
            return ResponseEntity.status(401).body(
                Map.of(
                    "message",
                    "Identifiants incorrects ou accès non autorisé"
                )
            );
        }

        Map<String, Object> utilisateur = users.get(0);

        session.setAttribute(
            "utilisateurId",
            utilisateur.get("id")
        );

        session.setAttribute("role", roleAttendu);

        return ResponseEntity.ok(utilisateur);
    }

    // US19 : Connexion Livreur
    @PostMapping("/login/livreur")
    public ResponseEntity<?> loginLivreur(
            @RequestBody Map<String, String> data,
            HttpSession session) {

        return connecter(data, session, "LIVREUR");
    }

    // US25 : Connexion Administrateur
    @PostMapping("/login/admin")
    public ResponseEntity<?> loginAdmin(
            @RequestBody Map<String, String> data,
            HttpSession session) {

        return connecter(data, session, "ADMIN");
    }

    // Vérifier la session du livreur
    @GetMapping("/livreur/me")
    public ResponseEntity<?> livreurConnecte(HttpSession session) {

        if (!"LIVREUR".equals(session.getAttribute("role"))) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Accès refusé")
            );
        }

        Object id = session.getAttribute("utilisateurId");

        List<Map<String, Object>> users = jdbcTemplate.queryForList(
            """
            SELECT id, nom, prenom, username, telephone, role
            FROM utilisateurs WHERE id = ?
            """,
            id
        );

        if (users.isEmpty()) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Utilisateur introuvable")
            );
        }

        return ResponseEntity.ok(users.get(0));
    }

    // Vérifier la session administrateur
    @GetMapping("/admin/me")
    public ResponseEntity<?> adminConnecte(HttpSession session) {

        if (!"ADMIN".equals(session.getAttribute("role"))) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Accès refusé")
            );
        }

        Object id = session.getAttribute("utilisateurId");

        List<Map<String, Object>> users = jdbcTemplate.queryForList(
            """
            SELECT id, nom, prenom, username, telephone, role
            FROM utilisateurs WHERE id = ?
            """,
            id
        );

        if (users.isEmpty()) {
            return ResponseEntity.status(401).body(
                Map.of("message", "Utilisateur introuvable")
            );
        }

        return ResponseEntity.ok(users.get(0));
    }
}
