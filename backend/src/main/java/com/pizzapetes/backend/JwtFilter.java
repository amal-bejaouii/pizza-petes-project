// Fichier : JwtFilter.java
// Filtre exécuté avant chaque requête : lit le token JWT dans l'en-tête
// "Authorization: Bearer <token>", le vérifie, puis met l'id et le rôle
// de l'utilisateur dans la requête. Les contrôleurs les lisent ensuite avec
// requete.getAttribute("utilisateurId") et requete.getAttribute("role").
// Le filtre ne bloque rien : c'est chaque contrôleur qui renvoie 401 ou 403.

// Paquet du back-end
package com.pizzapetes.backend;

// Exception d'entrée/sortie
import java.io.IOException;

// Interfaces des filtres et des requêtes HTTP
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.http.HttpServletRequest;

// Déclare le filtre comme composant Spring (activé automatiquement)
import org.springframework.stereotype.Component;

// Composant Spring : Spring Boot l'ajoute à toutes les requêtes
@Component
// Déclaration du filtre
public class JwtFilter implements Filter {

    // Service qui vérifie les tokens
    private final JwtService jwtService;

    // Constructeur : Spring fournit le JwtService
    public JwtFilter(JwtService jwtService) {
        this.jwtService = jwtService;
    }

    // Méthode appelée pour chaque requête
    @Override
    public void doFilter(ServletRequest req, ServletResponse res, FilterChain chaine)
            throws IOException, ServletException {

        // Requête HTTP
        HttpServletRequest requete = (HttpServletRequest) req;
        // En-tête Authorization envoyé par le site ou le mobile
        String entete = requete.getHeader("Authorization");

        // Si l'en-tête commence par "Bearer "...
        if (entete != null && entete.startsWith("Bearer ")) {
            // ... on vérifie le token qui suit
            JwtService.Utilisateur u = jwtService.verifier(entete.substring(7));
            // Token valide : on met l'id et le rôle dans la requête
            if (u != null) {
                requete.setAttribute("utilisateurId", u.id());
                requete.setAttribute("role", u.role());
            }
        }

        // Passe la requête au contrôleur
        chaine.doFilter(req, res);
    }
}
