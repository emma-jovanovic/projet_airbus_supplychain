# API Supply Chain Airbus Helicopters

Cette API met à disposition les pièces, les commandes fournisseurs et un indicateur de retard, pour un tableau de bord Power BI et des notebooks d'analyse. Les données sont synthétiques.

## Lancer l'API

Notebook `notebooks/06_api.ipynb`, cellule `demarrer()`. L'API répond sur http://127.0.0.1:8000, et sa documentation interactive est sur http://127.0.0.1:8000/docs.

## S'authentifier

Chaque demande apporte la clé d'API dans l'en-tête `X-API-Key`. La clé est rangée dans le fichier `.env`, qui ne part jamais sur GitHub.

## Les routes

| Méthode | Route | Paramètres | Ce qu'elle renvoie |
| --- | --- | --- | --- |
| GET | `/` | aucun | un message d'accueil |
| GET | `/pieces` | aucun | les 300 pièces (famille, criticité, coût, délai, fournisseur, risque) |
| GET | `/pieces/{code}` | `code` : numéro de la pièce, par exemple P00001 | la fiche d'une pièce, ou une erreur 404 |
| GET | `/commandes` | `debut`, `fin` (AAAA-MM-JJ), `limite` (100 par défaut, 1000 au plus), tous facultatifs | des commandes, de la plus ancienne à la plus récente |
| GET | `/kpi/retards-par-criticite` | aucun | pour chaque criticité (A, B, C) : nombre de commandes, écart moyen en jours entre réception et date promise, pourcentage de livraisons à l'heure |

Règle « à l'heure » : une commande est à l'heure si elle est reçue à la date promise ou avant.

## Codes de réponse

| Code | Sens |
| --- | --- |
| 200 | tout s'est bien passé |
| 401 | clé d'API absente ou incorrecte |
| 404 | pièce introuvable |
| 422 | paramètre invalide (par exemple une date impossible) |

## Sécurité

- L'API se connecte avec un compte MySQL en lecture seule : `analyste`.
- Chaque demande doit apporter la clé d'API.
- Données personnelles : aucune.