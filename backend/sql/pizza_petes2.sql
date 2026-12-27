-- ============================================================
-- Pizza Pete's : base de donnees complete (pizza_petes2)
-- SEUL script a utiliser pour installer ou mettre a jour la base.
--
-- 1. Dans pgAdmin, creer la base pizza_petes2 (si elle n'existe pas).
-- 2. Clic droit sur pizza_petes2 > Query Tool.
-- 3. Ouvrir ce fichier et l'executer (F5).
--
-- Le script peut etre relance sans risque (IF NOT EXISTS / ON CONFLICT) :
-- sur une base existante, il ajoute seulement ce qui manque.
-- Contenu : tables, menu (pizzas, tailles, garnitures), colonnes des
-- US09, US20, US23, US24, US26 et comptes de test.
-- Statuts de commande : Confirmee, En preparation, Prete, En livraison,
--                      Livree, Recuperee, Annulee.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------- Pizzas ----------
CREATE TABLE IF NOT EXISTS public.pizzas (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    description TEXT,
    prix NUMERIC(10,3) NOT NULL
);

INSERT INTO public.pizzas (id, nom, description, prix) VALUES
    (1, 'Neptune', 'Thon et fromage', 18.900),
    (2, 'Margherita', 'Tomate et mozzarella', 12.500),
    (3, 'Pepperoni', 'Pepperoni et fromage', 16.500),
    (4, '4 Fromages', 'Mélange de fromages', 17.500)
ON CONFLICT (id) DO NOTHING;

SELECT setval('public.pizzas_id_seq',
              (SELECT COALESCE(MAX(id), 1) FROM public.pizzas));

-- ---------- Utilisateurs ----------
CREATE TABLE IF NOT EXISTS public.utilisateurs (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    prenom VARCHAR(100) NOT NULL,
    username VARCHAR(100) NOT NULL UNIQUE,
    telephone VARCHAR(20) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(20) DEFAULT 'CLIENT'
);

ALTER TABLE public.utilisateurs
    ADD COLUMN IF NOT EXISTS role VARCHAR(20) DEFAULT 'CLIENT';

-- ---------- Commandes ----------
CREATE TABLE IF NOT EXISTS public.commandes (
    id SERIAL PRIMARY KEY,
    utilisateur_id INTEGER NOT NULL REFERENCES public.utilisateurs(id),
    date_commande TIMESTAMP NOT NULL DEFAULT NOW(),
    montant_total NUMERIC(10,3) NOT NULL CHECK (montant_total >= 0),
    statut VARCHAR(30) NOT NULL DEFAULT 'Confirmee'
);

-- US09
ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS mode_reception VARCHAR(10)
        CHECK (mode_reception IN ('LIVRAISON', 'RETRAIT')),
    ADD COLUMN IF NOT EXISTS adresse_livraison VARCHAR(255);

-- US20
ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS livreur_id INTEGER
        REFERENCES public.utilisateurs(id) ON DELETE SET NULL;

-- US23
ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS etat_livraison VARCHAR(30)
        CHECK (etat_livraison IN ('EN_ROUTE', 'PROCHE', 'ARRIVE',
                                  'RETARD', 'CLIENT_INJOIGNABLE')),
    ADD COLUMN IF NOT EXISTS date_etat_livraison TIMESTAMP;

-- US24
ALTER TABLE public.commandes
    ADD COLUMN IF NOT EXISTS date_livraison TIMESTAMP;

-- ---------- Details des commandes ----------
CREATE TABLE IF NOT EXISTS public.details_commande (
    id SERIAL PRIMARY KEY,
    commande_id INTEGER NOT NULL
        REFERENCES public.commandes(id) ON DELETE CASCADE,
    pizza_id INTEGER NOT NULL REFERENCES public.pizzas(id),
    quantite INTEGER NOT NULL CHECK (quantite > 0),
    prix_unitaire NUMERIC(10,3) NOT NULL CHECK (prix_unitaire >= 0),
    taille VARCHAR(30),
    pate VARCHAR(30),
    garnitures TEXT
);

-- ---------- Favoris ----------
CREATE TABLE IF NOT EXISTS public.favoris (
    id SERIAL PRIMARY KEY,
    utilisateur_id INTEGER NOT NULL REFERENCES public.utilisateurs(id),
    pizza_id INTEGER NOT NULL REFERENCES public.pizzas(id),
    UNIQUE (utilisateur_id, pizza_id)
);

-- ---------- Bonus : avis du client sur une commande livree ----------
CREATE TABLE IF NOT EXISTS public.avis (
    id SERIAL PRIMARY KEY,
    commande_id INTEGER NOT NULL UNIQUE
        REFERENCES public.commandes(id) ON DELETE CASCADE,
    utilisateur_id INTEGER NOT NULL
        REFERENCES public.utilisateurs(id) ON DELETE CASCADE,
    note INTEGER NOT NULL CHECK (note BETWEEN 1 AND 5),
    commentaire TEXT,
    date_avis TIMESTAMP NOT NULL DEFAULT NOW()
);

-- ---------- US28 : tailles et garnitures ----------
CREATE TABLE IF NOT EXISTS public.tailles (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(50) NOT NULL UNIQUE,
    supplement NUMERIC(10,3) NOT NULL DEFAULT 0
);

INSERT INTO public.tailles (nom, supplement) VALUES
    ('Petite', -2.000),
    ('Moyenne', 0.000),
    ('Grande', 4.000)
ON CONFLICT (nom) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.garnitures (
    id SERIAL PRIMARY KEY,
    nom VARCHAR(100) NOT NULL UNIQUE,
    prix NUMERIC(10,3) NOT NULL DEFAULT 1.500
);

INSERT INTO public.garnitures (nom, prix) VALUES
    ('Champignons', 1.500),
    ('Olives', 1.500),
    ('Poivrons', 1.500),
    ('Oignons', 1.500),
    ('Mozzarella', 1.500),
    ('Jambon de dinde', 1.500),
    ('Poulet', 1.500),
    ('Thon', 1.500)
ON CONFLICT (nom) DO NOTHING;

-- ---------- Comptes de test (connexion par telephone) ----------
-- Admin   : telephone 90000001  mot de passe admin123   -> connexion "Administrateur"
-- Livreur : telephone 90000002  mot de passe livreur123 -> connexion "Livreur"
-- Client  : telephone 90000003  mot de passe client123  -> connexion "Client"
INSERT INTO public.utilisateurs
    (nom, prenom, username, telephone, password_hash, role)
VALUES
    ('Admin', 'Test', 'admin_test', '90000001',
        crypt('admin123', gen_salt('bf')), 'ADMIN'),
    ('Livreur', 'Test', 'livreur_test', '90000002',
        crypt('livreur123', gen_salt('bf')), 'LIVREUR'),
    ('Client', 'Test', 'client_test', '90000003',
        crypt('client123', gen_salt('bf')), 'CLIENT')
ON CONFLICT (username) DO NOTHING;

-- ---------- Verification ----------
SELECT 'pizzas' AS table_name, COUNT(*) FROM public.pizzas
UNION ALL SELECT 'utilisateurs', COUNT(*) FROM public.utilisateurs
UNION ALL SELECT 'commandes', COUNT(*) FROM public.commandes
UNION ALL SELECT 'tailles', COUNT(*) FROM public.tailles
UNION ALL SELECT 'garnitures', COUNT(*) FROM public.garnitures;
