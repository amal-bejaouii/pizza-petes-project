// Fichier : BackendApplication.java
// Point d'entrée du back-end Spring Boot : lance le serveur sur le port 8080.
// Paquet (dossier) qui regroupe toutes les classes du back-end
package com.pizzapetes.backend;

// Classe qui sait démarrer une application Spring
import org.springframework.boot.SpringApplication;
// Annotation qui active la configuration automatique de Spring Boot
import org.springframework.boot.autoconfigure.SpringBootApplication;

// Marque cette classe comme application Spring Boot (scanne les contrôleurs du paquet)
@SpringBootApplication
// Classe principale du back-end
public class BackendApplication {

	// Méthode main : c'est elle qui est exécutée au lancement
	public static void main(String[] args) {
		// Démarre Spring Boot : serveur web, connexion PostgreSQL et contrôleurs
		SpringApplication.run(BackendApplication.class, args);
	}

}
