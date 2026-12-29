// Fichier : JwtService.java
// Crée et vérifie les tokens JWT (JSON Web Token) qui remplacent la session.
// Un token a 3 parties séparées par des points : en-tête.contenu.signature
//   - en-tête   : {"alg":"HS256","typ":"JWT"}
//   - contenu   : {"sub":12,"role":"CLIENT","iat":...,"exp":...}
//   - signature : HMAC-SHA256 de "en-tête.contenu" avec la clé secrète du serveur
// Chaque partie est encodée en Base64 URL. Si quelqu'un modifie le contenu
// (par exemple le rôle), la signature ne correspond plus et le token est refusé.

// Paquet du back-end
package com.pizzapetes.backend;

// Encodage des caractères en UTF-8
import java.nio.charset.StandardCharsets;
// Comparaison sûre de deux signatures
import java.security.MessageDigest;
// Encodage et décodage Base64
import java.util.Base64;
// Expressions régulières pour lire le contenu du token
import java.util.regex.Matcher;
import java.util.regex.Pattern;

// Calcul de la signature HMAC
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

// Lit une valeur de configuration (variable d'environnement)
import org.springframework.beans.factory.annotation.Value;
// Déclare cette classe comme un service géré par Spring
import org.springframework.stereotype.Service;

// Service Spring : une seule instance, injectée là où on en a besoin
@Service
// Déclaration de la classe
public class JwtService {

    // Durée de validité d'un token : 8 heures, en secondes
    private static final long DUREE_SECONDES = 8 * 60 * 60;

    // En-tête du token, toujours le même, déjà encodé en Base64 URL
    private static final String ENTETE = base64(
        "{\"alg\":\"HS256\",\"typ\":\"JWT\"}".getBytes(StandardCharsets.UTF_8)
    );

    // Clé secrète qui sert à signer les tokens (connue seulement du serveur)
    private final byte[] cle;

    // Constructeur : lit la clé dans la variable d'environnement JWT_SECRET,
    // ou utilise une clé par défaut pour le projet en local
    public JwtService(
            @Value("${JWT_SECRET:PizzaPetes-cle-secrete-locale-2026-a-changer-en-production}")
            String secret) {
        // Garde la clé sous forme d'octets
        this.cle = secret.getBytes(StandardCharsets.UTF_8);
    }

    // Crée un token pour un utilisateur et son rôle (appelée au login)
    public String creerToken(Object utilisateurId, String role) {
        // Date actuelle en secondes
        long maintenant = System.currentTimeMillis() / 1000;
        // Contenu du token : id, rôle, date de création, date d'expiration
        String contenu = "{\"sub\":" + utilisateurId
            + ",\"role\":\"" + role + "\""
            + ",\"iat\":" + maintenant
            + ",\"exp\":" + (maintenant + DUREE_SECONDES) + "}";
        // Partie non signée : en-tête.contenu
        String nonSigne = ENTETE + "." + base64(contenu.getBytes(StandardCharsets.UTF_8));
        // Token complet : en-tête.contenu.signature
        return nonSigne + "." + signer(nonSigne);
    }

    // Vérifie un token ; renvoie l'utilisateur et le rôle, ou null s'il est invalide
    public Utilisateur verifier(String token) {
        // Pas de token : personne n'est connecté
        if (token == null) {
            return null;
        }
        // Découpe le token en 3 parties
        String[] parties = token.split("\\.");
        // Il faut exactement 3 parties
        if (parties.length != 3) {
            return null;
        }
        // Recalcule la signature attendue
        String attendue = signer(parties[0] + "." + parties[1]);
        // Compare sans fuite de temps : refuse si la signature est fausse
        if (!MessageDigest.isEqual(
                attendue.getBytes(StandardCharsets.UTF_8),
                parties[2].getBytes(StandardCharsets.UTF_8))) {
            return null;
        }
        // Décode le contenu (on sait maintenant qu'il vient du serveur)
        String contenu;
        try {
            contenu = new String(
                Base64.getUrlDecoder().decode(parties[1]), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException e) {
            return null;
        }
        // Lit l'id, le rôle et la date d'expiration
        String sub = lire(contenu, "\"sub\":(\\d+)");
        String role = lire(contenu, "\"role\":\"([A-Z]+)\"");
        String exp = lire(contenu, "\"exp\":(\\d+)");
        // Un champ manque : token refusé
        if (sub == null || role == null || exp == null) {
            return null;
        }
        // Token expiré : refusé
        if (Long.parseLong(exp) < System.currentTimeMillis() / 1000) {
            return null;
        }
        // Token valide
        return new Utilisateur(Integer.valueOf(sub), role);
    }

    // Utilisateur lu dans un token valide
    public record Utilisateur(Integer id, String role) {}

    // Signature HMAC-SHA256 d'un texte avec la clé secrète
    private String signer(String texte) {
        try {
            // Algorithme HMAC-SHA256
            Mac mac = Mac.getInstance("HmacSHA256");
            // Initialise avec la clé secrète
            mac.init(new SecretKeySpec(cle, "HmacSHA256"));
            // Calcule la signature et l'encode en Base64 URL
            return base64(mac.doFinal(texte.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            // Ne devrait jamais arriver : HmacSHA256 est inclus dans Java
            throw new IllegalStateException("Signature JWT impossible", e);
        }
    }

    // Encode en Base64 URL sans "=" à la fin (format JWT)
    private static String base64(byte[] octets) {
        return Base64.getUrlEncoder().withoutPadding().encodeToString(octets);
    }

    // Cherche une valeur dans le contenu avec une expression régulière
    private static String lire(String texte, String motif) {
        Matcher m = Pattern.compile(motif).matcher(texte);
        return m.find() ? m.group(1) : null;
    }
}
