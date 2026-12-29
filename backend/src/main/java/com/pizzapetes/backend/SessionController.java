// Fichier : SessionController.java
// Route GET /api/session : dit au site si un utilisateur est connecté et avec quel rôle
// (lus dans le token JWT par JwtFilter).
// Paquet du back-end
package com.pizzapetes.backend;

// Annotations web de Spring (RestController, GetMapping...)
import org.springframework.web.bind.annotation.*;
// Requête HTTP : contient l'utilisateur lu dans le token JWT (voir JwtFilter)
import jakarta.servlet.http.HttpServletRequest;

// Map sert à renvoyer un objet JSON
import java.util.Map;

// Indique au site si quelqu'un est connecté, et avec quel statut
// (sert à empêcher un visiteur sans compte d'ajouter au panier)
// Cette classe répond aux requêtes HTTP en JSON
@RestController
// Autorise le site React à appeler l'API depuis un autre port
@CrossOrigin(
    // Liste des adresses autorisées
    origins = {
        // Site web React (Vite)
        "http://localhost:5173",
        // Application mobile Flutter en mode web
        "http://localhost:5174"
    },
    // Autorise credentials: "include" côté site
    allowCredentials = "true"
)
// Toutes les routes de cette classe commencent par /api
@RequestMapping("/api")
// Déclaration du contrôleur qui donne l'état de connexion
public class SessionController {

    // Route GET /api/session
    @GetMapping("/session")
    // Méthode appelée par cette route ; Spring fournit la requête automatiquement
    public Map<String, Object> session(HttpServletRequest requete) {

        // Lit le rôle enregistré à la connexion (CLIENT, LIVREUR ou ADMIN)
        Object role = requete.getAttribute("role");
        // Lit l'identifiant de l'utilisateur connecté
        Object utilisateurId = requete.getAttribute("utilisateurId");

        // Si l'un des deux manque, personne n'est connecté
        if (role == null || utilisateurId == null) {
            // Renvoie { connecte: false }
            return Map.of("connecte", false);
        }

        // Sinon on renvoie l'état connecté...
        return Map.of(
            // ... connecte = true
            "connecte", true,
            // ... et le rôle de l'utilisateur
            "role", role
        );
    }
}
