# Pizza Pete's

Application de commande de pizzas en ligne : site React (Vite), API Spring Boot et base PostgreSQL.

## 1. Base de données

Un seul script contient toute la base : `backend/sql/pizza_petes2.sql`.

1. Dans pgAdmin, créer la base `pizza_petes2` (clic droit sur « Databases » > Create > Database).
2. Clic droit sur `pizza_petes2` > **Query Tool**.
3. Ouvrir `backend/sql/pizza_petes2.sql` et l'exécuter (F5).

Le script peut être relancé sans risque : sur une base qui existe déjà, il ajoute seulement les tables et colonnes qui manquent. Après chaque mise à jour de la base sur Git, il suffit de le relancer.

Il crée aussi le menu (pizzas, tailles, garnitures) et trois comptes de test (administrateur, livreur et client). Leurs numéros et mots de passe sont écrits dans la section « Comptes de test » du script.

## 2. Backend (Spring Boot)

Dans `backend/src/main/resources/application.properties`, le mot de passe PostgreSQL doit être celui de votre installation.

```
cd backend
.\mvnw.cmd spring-boot:run
```

L'API démarre sur `http://localhost:8080` (message « Started BackendApplication »).

## 3. Site (React)

Dans un deuxième terminal, à la racine du projet :

```
npm install
npm run dev
```

Le site s'ouvre sur `http://localhost:5173`.

## 4. Connexion

Sur la page de connexion, choisir son statut : **Client**, **Livreur** ou **Administrateur**.
Un visiteur sans compte peut consulter le menu, mais doit se connecter pour ajouter des pizzas au panier.
