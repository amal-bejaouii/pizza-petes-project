package com.pizzapetes.backend;

import java.util.List;

// US17 (T21) : statuts possibles d'une commande, dans l'ordre d'avancement
public final class StatutCommande {

    public static final String CONFIRMEE = "Confirmee";
    public static final String EN_PREPARATION = "En preparation";
    public static final String PRETE = "Prete";
    public static final String EN_LIVRAISON = "En livraison";
    public static final String LIVREE = "Livree";
    public static final String RECUPEREE = "Recuperee";

    // US29 (T54) : commande annulée par l'administrateur
    public static final String ANNULEE = "Annulee";

    private StatutCommande() {
    }

    // Les étapes dépendent du mode de réception choisi
    public static List<String> etapes(String modeReception) {
        if ("RETRAIT".equals(modeReception)) {
            return List.of(CONFIRMEE, EN_PREPARATION, PRETE, RECUPEREE);
        }
        return List.of(CONFIRMEE, EN_PREPARATION, EN_LIVRAISON, LIVREE);
    }

    // Une commande terminée ou annulée ne change plus
    public static boolean estTerminee(String statut) {
        return LIVREE.equals(statut)
            || RECUPEREE.equals(statut)
            || ANNULEE.equals(statut);
    }
}
