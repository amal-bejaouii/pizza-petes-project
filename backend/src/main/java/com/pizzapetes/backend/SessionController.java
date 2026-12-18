package com.pizzapetes.backend;

import org.springframework.web.bind.annotation.*;
import jakarta.servlet.http.HttpSession;

import java.util.Map;

// Indique au site si quelqu'un est connecté, et avec quel statut
// (sert à empêcher un visiteur sans compte d'ajouter au panier)
@RestController
@CrossOrigin(
    origins = {
        "http://localhost:5173",
        "http://localhost:5174"
    },
    allowCredentials = "true"
)
@RequestMapping("/api")
public class SessionController {

    @GetMapping("/session")
    public Map<String, Object> session(HttpSession session) {

        Object role = session.getAttribute("role");
        Object utilisateurId = session.getAttribute("utilisateurId");

        if (role == null || utilisateurId == null) {
            return Map.of("connecte", false);
        }

        return Map.of(
            "connecte", true,
            "role", role
        );
    }
}
