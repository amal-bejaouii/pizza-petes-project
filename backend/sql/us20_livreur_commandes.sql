-- US20 : commandes attribuees a un livreur (a executer une fois sur pizza_petes2)

-- 1) Lier une commande au livreur qui doit la livrer
--    (la colonne reste vide tant que l'admin n'a pas affecte la commande, cf. US30)
ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS livreur_id INTEGER
        REFERENCES public.utilisateurs(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS commandes_livreur_id_idx
    ON public.commandes (livreur_id);

-- 2) Donnees de test, en attendant l'ecran d'affectation de l'admin (US30)
--    Remplacer 22000000 par le numero d'un compte LIVREUR existant.
-- UPDATE public.commandes
-- SET livreur_id = (SELECT id FROM public.utilisateurs
--                   WHERE telephone = '22000000' AND UPPER(role) = 'LIVREUR')
-- WHERE mode_reception = 'LIVRAISON' AND livreur_id IS NULL;

-- 3) Verifier
-- SELECT id, statut, mode_reception, livreur_id FROM public.commandes ORDER BY id;
