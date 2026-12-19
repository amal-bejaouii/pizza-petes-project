package com.pizzapetes.backend;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import jakarta.servlet.http.HttpSession;
import java.util.Map;
import java.util.List;

@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"   // necessaire pour la session (credentials: "include")
)
@RequestMapping("/api")
public class LoginController {

    private final JdbcTemplate jdbcTemplate;

    public LoginController(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(
            @RequestBody Map<String, String> data,
            HttpSession session) {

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
            SELECT id, nom, prenom, username, telephone,
                   UPPER(COALESCE(role, 'CLIENT')) AS role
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

        // Seuls les comptes CLIENT entrent dans l'espace client :
        // un livreur ou un administrateur doit choisir son propre statut
        String role = String.valueOf(users.get(0).get("role"));
        if (!"CLIENT".equals(role)) {
            String statut = "ADMIN".equals(role) ? "Administrateur" : "Livreur";
            return ResponseEntity.status(403).body(
                Map.of("message", "Ce compte n'est pas un compte client. "
                    + "Choisissez le statut \"" + statut + "\" pour vous connecter.")
            );
        }


        // Memoriser l'utilisateur connecte dans la session
        // (CommandeController lit "utilisateurId" pour valider la commande)
        session.setAttribute("utilisateurId", users.get(0).get("id"));
        // Définir le rôle du client
        session.setAttribute("role", "CLIENT");
        return ResponseEntity.ok(users.get(0));
    }

    // Deconnexion : on supprime la session
    @PostMapping("/logout")
    public ResponseEntity<?> logout(HttpSession session) {
        session.invalidate();
        return ResponseEntity.ok(Map.of("message", "Deconnecte"));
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


    // Modifier les informations personnelles d'un utilisateur
    @PutMapping("/profile/{id}")
    public ResponseEntity<?> modifierProfil(
            @PathVariable Integer id,
            @RequestBody Map<String, String> data) {

        // Recuperer les nouvelles informations
        String nom = data.get("nom");
        String prenom = data.get("prenom");
        String username = data.get("username");
        String telephone = data.get("telephone");

        // Verifier que tous les champs sont remplis
        if (nom == null || prenom == null || username == null
                || telephone == null
                || nom.isBlank() || prenom.isBlank()
                || username.isBlank() || telephone.isBlank()) {

            return ResponseEntity.badRequest().body(
                Map.of("message", "Tous les champs sont obligatoires")
            );
        }

        // Verifier le format du numero de telephone
        String telephoneNettoye = telephone.replaceAll("[^0-9]", "");

        if (!telephoneNettoye.matches("[0-9]{8}")) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Numero de telephone invalide")
            );
        }

        // Verifier que le username et le telephone
        // ne sont pas deja utilises par un autre utilisateur
        String checkSql = """
            SELECT COUNT(*)
            FROM utilisateurs
            WHERE (username = ? OR telephone = ?)
            AND id <> ?
            """;

        Integer count = jdbcTemplate.queryForObject(
            checkSql,
            Integer.class,
            username.trim(),
            telephoneNettoye,
            id
        );

        if (count != null && count > 0) {
            return ResponseEntity.status(409).body(
                Map.of("message", "Username ou telephone deja utilise")
            );
        }

        // Mettre a jour les informations dans PostgreSQL
        String updateSql = """
            UPDATE utilisateurs
            SET nom = ?, prenom = ?, username = ?, telephone = ?
            WHERE id = ?
            """;

        int lignesModifiees = jdbcTemplate.update(
            updateSql,
            nom.trim(),
            prenom.trim(),
            username.trim(),
            telephoneNettoye,
            id
        );

        // Verifier si l'utilisateur existe
        if (lignesModifiees == 0) {
            return ResponseEntity.notFound().build();
        }

        return ResponseEntity.ok(
            Map.of(
                "message", "Profil modifie avec succes",
                "id", id,
                "nom", nom.trim(),
                "prenom", prenom.trim(),
                "username", username.trim(),
                "telephone", telephoneNettoye
            )
        );
    }

}