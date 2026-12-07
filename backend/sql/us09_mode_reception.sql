-- US09 : mode de reception de la commande (a executer une fois sur pizza_petes2)
ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS mode_reception VARCHAR(10)
        CHECK (mode_reception IN ('LIVRAISON', 'RETRAIT')),
    ADD COLUMN IF NOT EXISTS adresse_livraison VARCHAR(255);
