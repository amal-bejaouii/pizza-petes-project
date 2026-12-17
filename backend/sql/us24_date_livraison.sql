-- US24 : date de livraison enregistree a la confirmation (a executer une fois sur pizza_petes2)
-- Prerequis : us20_livreur_commandes.sql

ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS date_livraison TIMESTAMP;

-- Pour tester avant l'US22 (prise en charge) : passer une commande attribuee en livraison
-- UPDATE public.commandes SET statut = 'En livraison' WHERE id = 1;

-- Verifier
-- SELECT id, statut, livreur_id, date_livraison FROM public.commandes ORDER BY id;
