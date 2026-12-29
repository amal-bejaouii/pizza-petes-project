-- Fichier : ajout_codes_promo.sql
-- Code promo : table des codes + colonnes code_promo et remise dans les commandes.
-- À exécuter une fois dans pgAdmin (base pizza_petes2) : Query Tool, coller, F5.
-- Relançable : rien n'est créé ni ajouté deux fois.

-- Table des codes promo
CREATE TABLE IF NOT EXISTS public.codes_promo (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Code saisi par le client, en majuscules et unique
    code VARCHAR(30) NOT NULL UNIQUE,
    -- Réduction en pourcentage, de 1 à 90 %
    pourcentage INTEGER NOT NULL CHECK (pourcentage BETWEEN 1 AND 90),
    -- Montant minimum de la commande pour utiliser le code (0 = pas de minimum)
    minimum NUMERIC(10,3) NOT NULL DEFAULT 0 CHECK (minimum >= 0),
    -- Le code peut être désactivé sans le supprimer
    actif BOOLEAN NOT NULL DEFAULT TRUE,
    -- Dernier jour de validité (NULL = pas de date de fin)
    date_fin DATE
);

-- Codes d'exemple (ajoutés seulement s'ils n'existent pas)
INSERT INTO public.codes_promo (code, pourcentage, minimum, actif, date_fin) VALUES
    -- 10 % sur toute commande, sans date de fin
    ('PIZZA10', 10, 0, TRUE, NULL),
    -- 15 % dès 30 DT
    ('BIENVENUE15', 15, 30.000, TRUE, NULL),
    -- 20 % dès 40 DT, jusqu'au 31 janvier 2027
    ('NOUVELAN20', 20, 40.000, TRUE, '2027-01-31'),
    -- Code expiré, pour tester le message d'erreur
    ('ETE2026', 25, 0, TRUE, '2026-08-31')
ON CONFLICT (code) DO NOTHING;

-- Colonnes de la commande : code utilisé et remise en DT
ALTER TABLE public.commandes
    -- code promo utilisé (NULL si aucun)
    ADD COLUMN IF NOT EXISTS code_promo VARCHAR(30),
    -- remise en DT (0 si aucun code)
    ADD COLUMN IF NOT EXISTS remise NUMERIC(10,3) NOT NULL DEFAULT 0 CHECK (remise >= 0);

-- Affiche les codes pour vérifier
SELECT code, pourcentage, minimum, actif, date_fin FROM public.codes_promo ORDER BY id;
