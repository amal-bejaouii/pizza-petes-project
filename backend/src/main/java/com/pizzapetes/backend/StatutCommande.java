// Fichier : StatutCommande.java
// Liste centralisée des statuts d'une commande et des étapes selon le mode de réception.
// Paquet du back-end
package com.pizzapetes.backend;

// List sert à renvoyer une liste d'étapes
import java.util.List;

// US17 (T21) : statuts possibles d'une commande, dans l'ordre d'avancement
// Classe finale : on ne peut pas en hériter, elle ne contient que des constantes
public final class StatutCommande {

    // Statut donné à une commande juste après sa validation
    public static final String CONFIRMEE = "Confirmee";
    // L'admin a commencé à préparer la commande
    public static final String EN_PREPARATION = "En preparation";
    // Commande prête à être récupérée (mode RETRAIT)
    public static final String PRETE = "Prete";
    // Le livreur est en route (mode LIVRAISON)
    public static final String EN_LIVRAISON = "En livraison";
    // Commande remise au client par le livreur
    public static final String LIVREE = "Livree";
    // Commande récupérée sur place par le client
    public static final String RECUPEREE = "Recuperee";

    // US29 (T54) : commande annulée par l'administrateur
    // Commande annulée : elle ne change plus de statut
    public static final String ANNULEE = "Annulee";

    // Constructeur privé : on n'instancie jamais cette classe
    private StatutCommande() {
    }

    // Les étapes dépendent du mode de réception choisi
    // Renvoie la liste ordonnée des étapes pour un mode donné
    public static List<String> etapes(String modeReception) {
        // Si le client vient chercher sa commande
        if ("RETRAIT".equals(modeReception)) {
            // Étapes du retrait sur place
            return List.of(CONFIRMEE, EN_PREPARATION, PRETE, RECUPEREE);
        }
        // Sinon (LIVRAISON) : étapes de la livraison à domicile
        return List.of(CONFIRMEE, EN_PREPARATION, EN_LIVRAISON, LIVREE);
    }

    // Une commande terminée ou annulée ne change plus
    // Renvoie vrai si la commande est finie (livrée, récupérée ou annulée)
    public static boolean estTerminee(String statut) {
        // Livrée...
        return LIVREE.equals(statut)
            // ... ou récupérée ...
            || RECUPEREE.equals(statut)
            // ... ou annulée
            || ANNULEE.equals(statut);
    }
}
