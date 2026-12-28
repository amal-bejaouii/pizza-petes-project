// Fichier : SessionController.java
// Route GET /api/session : dit au site si un utilisateur est connecté et avec quel rôle.
// Paquet du back-end
package com.pizzapetes.backend;

// Annotations web de Spring (RestController, GetMapping...)
import org.springframework.web.bind.annotation.*;
// HttpSession : la session HTTP qui garde l'utilisateur connecté
import jakarta.servlet.http.HttpSession;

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
    // Autorise l'envoi du cookie de session
    allowCredentials = "true"
)
// Toutes les routes de cette classe commencent par /api
@RequestMapping("/api")
// Déclaration du contrôleur de session
public class SessionController {

    // Route GET /api/session
    @GetMapping("/session")
    // Méthode appelée par cette route ; Spring fournit la session automatiquement
    public Map<String, Object> session(HttpSession session) {

        // Lit le rôle enregistré à la connexion (CLIENT, LIVREUR ou ADMIN)
        Object role = session.getAttribute("role");
        // Lit l'identifiant de l'utilisateur connecté
        Object utilisateurId = session.getAttribute("utilisateurId");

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
