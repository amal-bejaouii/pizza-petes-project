-- US23 : etat de la livraison mis a jour par le livreur (a executer une fois sur pizza_petes2)
-- Prerequis : us20_livreur_commandes.sql

ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS etat_livraison VARCHAR(30)
        CHECK (etat_livraison IN (
            'EN_ROUTE',
            'PROCHE',
            'ARRIVE',
            'RETARD',
            'CLIENT_INJOIGNABLE'
        )),
    ADD COLUMN IF NOT EXISTS date_etat_livraison TIMESTAMP;

-- Verifier
-- SELECT id, statut, livreur_id, etat_livraison, date_etat_livraison
-- FROM public.commandes ORDER BY id;
