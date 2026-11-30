-- Connexion par numero de telephone (au lieu de l'email)
-- A executer UNE FOIS sur la base pizza_petes2 (pgAdmin > Query Tool, ou psql)

-- 1) Ajouter la colonne telephone si elle n'existe pas
ALTER TABLE utilisateurs
  ADD COLUMN IF NOT EXISTS telephone VARCHAR(20);

-- 2) Un numero = un seul compte (ignore les lignes vides)
CREATE UNIQUE INDEX IF NOT EXISTS utilisateurs_telephone_unique
  ON utilisateurs (telephone)
  WHERE telephone IS NOT NULL;

-- 3) Donner un numero aux comptes existants (exemple : remplace l'email et le numero)
-- UPDATE utilisateurs SET telephone = '22123456' WHERE email = 'ton@email.com';

-- 4) Verifier
-- SELECT id, nom, prenom, telephone, email FROM utilisateurs;
