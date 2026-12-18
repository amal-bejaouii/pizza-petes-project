// Vérifie auprès du serveur si un client est connecté
export async function clientConnecte() {
  try {
    const response = await fetch("http://localhost:8080/api/session", {
      credentials: "include"
    });

    if (!response.ok) {
      return false;
    }

    const data = await response.json();
    return data.connecte === true && data.role === "CLIENT";

  } catch {
    return false;
  }
}

export const MESSAGE_CONNEXION =
  "Connectez-vous ou créez un compte client pour ajouter des pizzas au panier.";
