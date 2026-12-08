<!--
  MODÈLE DE README — Pipeline Data, séquence 1, chapitre 5
  Les blocs comme celui-ci sont des consignes : GitHub ne les affiche pas.
  Remplace chaque [crochet] par ton texte, puis supprime les crochets.
  Repères Markdown : une ligne qui commence par # est un titre ; une ligne qui commence par - est une puce.
-->

# Projet final Airbus Helicopters

<!-- Une phrase qui dit ce que fait ton projet. Exemple : « Prévoir la production de 6 boulangeries selon la météo pour réduire les invendus. » -->
Repérer les références qui ont le plus de retard (en incluant les manquants comme retards extrêmes) pour agir en priorité dessus.

0. Installer les bibliothèques : `pip install -r requirements.txt`

## 1. Le problème

<!-- Reprends ta fiche projet : le contexte en 2 ou 3 phrases, la question centrale, l'utilisateur. -->
- **Contexte** : Pour absorber la hausse des commandes, Airbus Helicopters doit accélérer sa production : son carnet de commandes atteignait 1 122 hélicoptères fin septembre 2026 (source : résultats à neuf mois 2026 d'Airbus). Cependant, la moindre pièce manquante ou en retard bloque toute la chaîne d'assemblage.
- **Question centrale** : Comment identifier et prioriser les références critiques à partir des écarts de délais pour sécuriser la montée en cadence d'Airbus Helicopters ?
- **Utilisateur** : Les managers du département logistique 

## 2. Les données

<!-- Une ligne par source envisagée, comme dans ta fiche projet. -->
| Source | Type | Ce qu'elle apporte | comment je la récupère et à quel rythme |
| --- | --- | --- | --- |
| Kaggle, Aerospace Supply Chain Performance & Forecasting | CSV (3 fichiers) | Contient les références de pièces, les délais promis et réels de chaque commande fournisseur, ainsi que l'historique hebdomadaire des ruptures. Jeu de données synthétique. Permet de calculer mes indicateurs et d'identifier les composants critiques | Téléchargés par script Python avec l'API de Kaggle (kagglehub), une seule fois, puis rangés dans `data/raw/`. |
| Indice GSCPI, publié par la Réserve fédérale de New York  | Excel |Mesure mensuelle des tensions mondiales sur les chaînes d'approvisionnement, afin d’effectuer un croisement avec les retards de la chaine logistique aéronautique et savoir si les retards suivent les tensions mondiales ou s'ils sont propres à certaines références. | Fichier Excel téléchargé par script Python depuis son URL, à relancer chaque mois. |
| API Frankfurter (BCE) | API (JSON) | Taux de change EUR/USD, ramené à une moyenne par mois. Le taux de change peut influencer le coût d'achat des pièces ; je teste si le croisement mensuel révèle un lien | Appel de l'API par script Python, sans clé, pour la période 2022 à 2024 (à relancer pour une autre période). |

## 3. L'organisation du dépôt

<!-- Laisse cette liste telle quelle : elle décrit les dossiers créés au chapitre 3. -->
- `data/raw/` : les données brutes, telles que reçues, jamais modifiées
- `data/processed/` : les données nettoyées, prêtes pour l'analyse
- `notebooks/` : les notebooks Jupyter d'exploration et d'analyse
- `scripts/` : les scripts Python du projet
- `sql/` : les requêtes SQL
- `api/` : l'API du projet
- `dashboard/` : le rapport Power BI et ses captures d'écran
- `docs/` : la fiche projet et les documents du projet

## 4. Les technologies utilisées

- **Python** (pandas, requests, SQLAlchemy) pour collecter, préparer et charger les données
- **MySQL** pour la base de données, avec un fichier SQL qui crée les tables et leurs règles
- **FastAPI** pour l'API qui met les données à disposition
- **Power BI** pour le tableau de bord (à venir)
- **Git et GitHub** pour garder la trace du projet

## 5. Comment lancer les principaux scripts

Les scripts se lancent depuis un notebook du dossier `notebooks/`, dans cet ordre :

1. `notebooks/02_collecte.ipynb` : récupère les 3 sources dans `data/raw/`
2. `%run ../scripts/pipeline.py` : nettoie, prépare et contrôle les données, puis les range dans `data/processed/`
3. `%run ../scripts/charger_base.py` : crée la base MySQL `airbus_supplychain` (5 tables) et la remplit
4. `notebooks/06_api.ipynb` : démarre l'API (voir `api/README.md`)

Prérequis : MySQL démarré et un fichier `.env` (identifiants MySQL), qui n'est jamais publié sur GitHub.

Les données de commandes et de stock sont synthétiques : mon croisement avec le GSCPI et les taux de change teste ma méthode, il ne prouve rien sur le monde réel.

## 6. L'avancement

<!-- Les étapes de ton projet. La première est faite. Tu cocheras les suivantes une fois le module terminé, quand tu appliqueras chaque méthode à ton projet : remplace alors [ ] par [x]. -->
- [x] Sujet choisi, dossiers créés, dépôt publié
- [x] Collecte des données
- [X] Nettoyage et dataset final
- [X] Stockage en base
- [X] API
- [X] Requêtes SQL
- [X] Analyse et tableau de bord

---
Emma Jovanovic · Formation Data Analyst & IA · DataSuits
