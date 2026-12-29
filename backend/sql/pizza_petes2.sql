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

-- Active pgcrypto : fournit crypt() et gen_salt() pour crypter les mots de passe
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------- Pizzas ----------
-- Crée la table des pizzas si elle n'existe pas
CREATE TABLE IF NOT EXISTS public.pizzas (
    -- Identifiant auto-incrémenté (clé primaire)
    id SERIAL PRIMARY KEY,
    -- Nom obligatoire
    nom VARCHAR(100) NOT NULL,
    -- Description facultative
    description TEXT,
    -- Prix en dinars avec 3 décimales (millimes)
    prix NUMERIC(10,3) NOT NULL
);

-- Insère les 4 pizzas du menu de départ
INSERT INTO public.pizzas (id, nom, description, prix) VALUES
    -- Pizza 1
    (1, 'Neptune', 'Thon et fromage', 18.900),
    -- Pizza 2
    (2, 'Margherita', 'Tomate et mozzarella', 12.500),
    -- Pizza 3
    (3, 'Pepperoni', 'Pepperoni et fromage', 16.500),
    -- Pizza 4
    (4, '4 Fromages', 'Mélange de fromages', 17.500)
-- Si l'id existe déjà, on ne fait rien (script relançable)
ON CONFLICT (id) DO NOTHING;

-- Recale le compteur des id après les insertions manuelles...
SELECT setval('public.pizzas_id_seq',
              -- ... sur le plus grand id existant
              (SELECT COALESCE(MAX(id), 1) FROM public.pizzas));

-- Nouvelles pizzas du Sprint 2 (ajoutées seulement si leur nom n'existe pas encore)
INSERT INTO public.pizzas (nom, description, prix)
SELECT v.nom, v.description, v.prix
FROM (VALUES
    -- Pizza 5
    ('Végétarienne', 'Poivrons, champignons, oignons rouges, olives et mozzarella', 15.500, 1),
    -- Pizza 6
    ('Poulet BBQ', 'Poulet grillé, sauce barbecue, oignons rouges et mozzarella', 19.500, 2),
    -- Pizza 7
    ('Tunisienne', 'Merguez, harissa, œuf, olives noires et mozzarella', 18.500, 3)
) AS v(nom, description, prix, ordre)
WHERE NOT EXISTS (SELECT 1 FROM public.pizzas p WHERE p.nom = v.nom)
-- Garde l'ordre de la liste pour les id
ORDER BY v.ordre;

-- ---------- Utilisateurs ----------
-- Table des comptes (clients, livreurs, administrateurs)
CREATE TABLE IF NOT EXISTS public.utilisateurs (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Nom
    nom VARCHAR(100) NOT NULL,
    -- Prénom
    prenom VARCHAR(100) NOT NULL,
    -- Nom d'utilisateur unique
    username VARCHAR(100) NOT NULL UNIQUE,
    -- Téléphone unique (sert à la connexion)
    telephone VARCHAR(20) UNIQUE,
    -- Mot de passe crypté (bcrypt), jamais en clair
    password_hash VARCHAR(255) NOT NULL,
    -- Rôle : CLIENT par défaut
    role VARCHAR(20) DEFAULT 'CLIENT'
);

-- Pour une ancienne base sans colonne role...
ALTER TABLE public.utilisateurs
    -- ... on l'ajoute
    ADD COLUMN IF NOT EXISTS role VARCHAR(20) DEFAULT 'CLIENT';

-- ---------- Commandes ----------
-- Table des commandes
CREATE TABLE IF NOT EXISTS public.commandes (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Client qui a passé la commande (clé étrangère)
    utilisateur_id INTEGER NOT NULL REFERENCES public.utilisateurs(id),
    -- Date et heure, maintenant par défaut
    date_commande TIMESTAMP NOT NULL DEFAULT NOW(),
    -- Total, jamais négatif
    montant_total NUMERIC(10,3) NOT NULL CHECK (montant_total >= 0),
    -- Statut de départ : Confirmee
    statut VARCHAR(30) NOT NULL DEFAULT 'Confirmee'
);

-- US09
-- Ajoute les colonnes de la US09 :
ALTER TABLE public.commandes
    -- mode de réception...
    ADD COLUMN IF NOT EXISTS mode_reception VARCHAR(10)
        -- ... limité à LIVRAISON ou RETRAIT
        CHECK (mode_reception IN ('LIVRAISON', 'RETRAIT')),
    -- adresse de livraison
    ADD COLUMN IF NOT EXISTS adresse_livraison VARCHAR(255);

-- US20
-- Ajoute la colonne de la US20 :
ALTER TABLE public.commandes
    -- livreur affecté...
    ADD COLUMN IF NOT EXISTS livreur_id INTEGER
        -- ... si son compte est supprimé, la colonne repasse à NULL
        REFERENCES public.utilisateurs(id) ON DELETE SET NULL;

-- US23
-- Ajoute les colonnes de la US23 :
ALTER TABLE public.commandes
    -- dernier état donné par le livreur...
    ADD COLUMN IF NOT EXISTS etat_livraison VARCHAR(30)
        -- ... limité à ces valeurs...
        CHECK (etat_livraison IN ('EN_ROUTE', 'PROCHE', 'ARRIVE',
                                  -- ... (suite)
                                  'RETARD', 'CLIENT_INJOIGNABLE')),
    -- date de ce dernier état
    ADD COLUMN IF NOT EXISTS date_etat_livraison TIMESTAMP;

-- US24
-- Ajoute la colonne de la US24 :
ALTER TABLE public.commandes
    -- date de remise au client
    ADD COLUMN IF NOT EXISTS date_livraison TIMESTAMP;

-- ---------- Details des commandes ----------
-- Table des lignes de commande (une ligne par pizza)
CREATE TABLE IF NOT EXISTS public.details_commande (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Commande concernée...
    commande_id INTEGER NOT NULL
        -- ... si la commande est supprimée, ses lignes le sont aussi
        REFERENCES public.commandes(id) ON DELETE CASCADE,
    -- Pizza commandée
    pizza_id INTEGER NOT NULL REFERENCES public.pizzas(id),
    -- Quantité strictement positive
    quantite INTEGER NOT NULL CHECK (quantite > 0),
    -- Prix unitaire calculé au moment de la commande
    prix_unitaire NUMERIC(10,3) NOT NULL CHECK (prix_unitaire >= 0),
    -- Taille choisie
    taille VARCHAR(30),
    -- Pâte choisie
    pate VARCHAR(30),
    -- Garnitures choisies, en texte
    garnitures TEXT
);

-- ---------- Favoris ----------
-- Table des favoris
CREATE TABLE IF NOT EXISTS public.favoris (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Client
    utilisateur_id INTEGER NOT NULL REFERENCES public.utilisateurs(id),
    -- Pizza
    pizza_id INTEGER NOT NULL REFERENCES public.pizzas(id),
    -- Un client ne peut pas mettre deux fois la même pizza
    UNIQUE (utilisateur_id, pizza_id)
);

-- ---------- Bonus : avis du client sur une commande livree ----------
-- Table des avis
CREATE TABLE IF NOT EXISTS public.avis (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Commande notée (une seule note par commande)...
    commande_id INTEGER NOT NULL UNIQUE
        -- ... supprimée avec la commande
        REFERENCES public.commandes(id) ON DELETE CASCADE,
    -- Client qui a noté...
    utilisateur_id INTEGER NOT NULL
        -- ... supprimé avec le compte
        REFERENCES public.utilisateurs(id) ON DELETE CASCADE,
    -- Note entre 1 et 5
    note INTEGER NOT NULL CHECK (note BETWEEN 1 AND 5),
    -- Commentaire facultatif
    commentaire TEXT,
    -- Date, maintenant par défaut
    date_avis TIMESTAMP NOT NULL DEFAULT NOW()
);

-- ---------- US28 : tailles et garnitures ----------
-- Table des tailles
CREATE TABLE IF NOT EXISTS public.tailles (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Nom unique
    nom VARCHAR(50) NOT NULL UNIQUE,
    -- Supplément ajouté au prix de la pizza (peut être négatif)
    supplement NUMERIC(10,3) NOT NULL DEFAULT 0
);

-- Tailles de départ
INSERT INTO public.tailles (nom, supplement) VALUES
    -- Petite : 2 DT de moins
    ('Petite', -2.000),
    -- Moyenne : prix normal
    ('Moyenne', 0.000),
    -- Grande : 4 DT de plus
    ('Grande', 4.000)
-- Déjà présente : on ne fait rien
ON CONFLICT (nom) DO NOTHING;

-- Table des garnitures
CREATE TABLE IF NOT EXISTS public.garnitures (
    -- Identifiant
    id SERIAL PRIMARY KEY,
    -- Nom unique
    nom VARCHAR(100) NOT NULL UNIQUE,
    -- Prix de la garniture
    prix NUMERIC(10,3) NOT NULL DEFAULT 1.500
);

-- Garnitures de départ, toutes à 1,500 DT
INSERT INTO public.garnitures (nom, prix) VALUES
    ('Champignons', 1.500),
    ('Olives', 1.500),
    ('Poivrons', 1.500),
    ('Oignons', 1.500),
    ('Mozzarella', 1.500),
    ('Jambon de dinde', 1.500),
    ('Poulet', 1.500),
    ('Thon', 1.500)
-- Déjà présente : on ne fait rien
ON CONFLICT (nom) DO NOTHING;

-- ---------- Comptes de test (connexion par telephone) ----------
-- Admin   : telephone 90000001  mot de passe admin123   -> connexion "Administrateur"
-- Livreur : telephone 90000002  mot de passe livreur123 -> connexion "Livreur"
-- Client  : telephone 90000003  mot de passe client123  -> connexion "Client"
-- Crée les trois comptes de test
INSERT INTO public.utilisateurs
    -- Colonnes remplies
    (nom, prenom, username, telephone, password_hash, role)
-- Valeurs
VALUES
    -- Compte administrateur...
    ('Admin', 'Test', 'admin_test', '90000001',
        -- ... mot de passe crypté par bcrypt
        crypt('admin123', gen_salt('bf')), 'ADMIN'),
    -- Compte livreur...
    ('Livreur', 'Test', 'livreur_test', '90000002',
        -- ... mot de passe crypté
        crypt('livreur123', gen_salt('bf')), 'LIVREUR'),
    -- Compte client...
    ('Client', 'Test', 'client_test', '90000003',
        -- ... mot de passe crypté
        crypt('client123', gen_salt('bf')), 'CLIENT')
-- Si le username existe déjà, on ne fait rien
ON CONFLICT (username) DO NOTHING;

-- ---------- Codes promo ----------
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


-- ---------- Verification ----------
-- Affiche le nombre de lignes de chaque table pour vérifier l'installation
SELECT 'pizzas' AS table_name, COUNT(*) FROM public.pizzas
UNION ALL SELECT 'utilisateurs', COUNT(*) FROM public.utilisateurs
UNION ALL SELECT 'commandes', COUNT(*) FROM public.commandes
UNION ALL SELECT 'tailles', COUNT(*) FROM public.tailles
UNION ALL SELECT 'garnitures', COUNT(*) FROM public.garnitures;
