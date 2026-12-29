-- Fichier : ajout_nouvelles_pizzas.sql
-- Ajoute 3 nouvelles pizzas au menu (Végétarienne, Poulet BBQ, Tunisienne).
-- À exécuter une fois dans pgAdmin (base pizza_petes2) : Query Tool, coller, F5.
-- Relançable : une pizza qui existe déjà (même nom) n'est pas ajoutée deux fois.

-- Recale le compteur des id sur le plus grand id existant
SELECT setval('public.pizzas_id_seq', (SELECT COALESCE(MAX(id), 1) FROM public.pizzas));

-- Insère les pizzas qui n'existent pas encore
INSERT INTO public.pizzas (nom, description, prix)
-- Liste des nouvelles pizzas...
SELECT v.nom, v.description, v.prix
FROM (VALUES
    -- Pizza végétarienne
    ('Végétarienne', 'Poivrons, champignons, oignons rouges, olives et mozzarella', 15.500, 1),
    -- Pizza au poulet et sauce barbecue
    ('Poulet BBQ', 'Poulet grillé, sauce barbecue, oignons rouges et mozzarella', 19.500, 2),
    -- Pizza épicée à la tunisienne
    ('Tunisienne', 'Merguez, harissa, œuf, olives noires et mozzarella', 18.500, 3)
) AS v(nom, description, prix, ordre)
-- ... sans doublon de nom
WHERE NOT EXISTS (SELECT 1 FROM public.pizzas p WHERE p.nom = v.nom)
-- Garde l'ordre de la liste pour les id
ORDER BY v.ordre;

-- Affiche le menu complet pour vérifier
SELECT id, nom, prix FROM public.pizzas ORDER BY id;
