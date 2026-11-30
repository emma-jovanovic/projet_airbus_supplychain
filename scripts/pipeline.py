"""Pipeline de mon projet : prépare mes données brutes et les range dans data/processed/.

À lancer depuis une cellule d'un notebook du dossier notebooks/ :  %run ../scripts/pipeline.py
Il reprend les recettes 7, 8 et 9 de mon notebook 03_preparation :
nettoyer, homogénéiser, joindre et agréger, contrôler, puis enregistrer.
"""
import logging
import os
import sys

import pandas as pd

RAW = "../data/raw/"                 # mes fichiers bruts (jamais modifiés)
PROCESSED = "../data/processed/"     # mes fichiers préparés

# Le journal : chaque message s'affiche sous la cellule et s'ajoute au fichier pipeline.log
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(message)s",
    datefmt="%d/%m/%Y %H:%M:%S",
    handlers=[logging.FileHandler("../pipeline.log", encoding="utf-8"), logging.StreamHandler(sys.stdout)],
    force=True,
)
journal = logging.getLogger("pipeline")


def charger():
    """Lit mes 5 fichiers bruts."""
    sources = {
        "commandes": pd.read_csv(RAW + "purchase_orders.csv"),            # source 1 : Kaggle
        "pieces": pd.read_csv(RAW + "parts_master.csv"),                  # source 1 : Kaggle
        "historique": pd.read_csv(RAW + "supply_chain_history.csv"),      # source 1 : Kaggle
        "gscpi": pd.read_excel(RAW + "gscpi_data.xls"),                   # source 2 : indice GSCPI
        "taux": pd.read_json(RAW + "taux_change_eur_usd.json"),           # source 3 : API Frankfurter
    }
    for nom, source in sources.items():
        journal.info(f"Chargement : {nom} = {len(source)} lignes")
    return sources


def nettoyer(sources):
    """Recette 7 : lignes vides et doublons."""
    # GSCPI : le fichier contient des lignes vides en haut. Ma règle : une ligne doit avoir une date ET une valeur
    avant = len(sources["gscpi"])
    sources["gscpi"] = sources["gscpi"].dropna(subset=["Date", "GSCPI"])
    journal.info(f"Nettoyage : gscpi, {avant - len(sources['gscpi'])} lignes vides supprimées")
    # Toutes les sources : je supprime les lignes en double
    for nom in sources:
        avant = len(sources[nom])
        sources[nom] = sources[nom].drop_duplicates()
        journal.info(f"Nettoyage : {nom}, {avant - len(sources[nom])} doublons supprimés")
    return sources


def homogeneiser(sources):
    """Recette 8 : types des dates, noms de colonnes, colonnes inutiles."""
    # Dans un CSV, une date est du texte : je la transforme en vraie date
    for colonne in ["order_date", "promised_date", "receipt_date"]:
        sources["commandes"][colonne] = pd.to_datetime(sources["commandes"][colonne])
    sources["historique"]["date"] = pd.to_datetime(sources["historique"]["date"])

    # GSCPI : noms de colonnes en minuscules, et date lue au format "31-Jan-1998"
    sources["gscpi"] = sources["gscpi"].rename(columns={"Date": "date", "GSCPI": "gscpi"})
    sources["gscpi"]["date"] = pd.to_datetime(sources["gscpi"]["date"], format="%d-%b-%Y")

    # Taux de change : je retire base et quote (toujours EUR et USD) et je renomme le taux
    sources["taux"] = sources["taux"].drop(columns=["base", "quote"]).rename(columns={"rate": "taux_eur_usd"})
    sources["taux"]["date"] = pd.to_datetime(sources["taux"]["date"])
    journal.info("Homogénéisation : dates en vraies dates, colonnes renommées")
    return sources


def assembler(sources):
    """Recette 9 : jointure, clé annee + mois, taux de change mensuel, résumé."""
    commandes = sources["commandes"].merge(sources["pieces"], on="part_id", how="left")
    journal.info(f"Jointure : {len(sources['commandes'])} lignes avant, {len(commandes)} lignes après")

    historique, gscpi, taux = sources["historique"], sources["gscpi"], sources["taux"]

    # La clé commune : annee et mois, dans chaque source
    for table, colonne in [(commandes, "order_date"), (historique, "date"), (gscpi, "date"), (taux, "date")]:
        table["annee"] = table[colonne].dt.year
        table["mois"] = table[colonne].dt.month

    # Le taux de change : de un taux par jour à un taux moyen par mois
    taux_mensuel = taux.groupby(["annee", "mois"], as_index=False)["taux_eur_usd"].mean().round(4)
    taux_mensuel = taux_mensuel.rename(columns={"taux_eur_usd": "taux_eur_usd_moyen"})

    # Un résumé simple : quantités commandées et reçues, additionnées par mois
    resume = commandes.groupby(["annee", "mois"], as_index=False)[["ordered_qty", "received_qty"]].sum()

    # Le nom de chaque table est le nom du fichier enregistré
    return {
        "commandes_enrichies": commandes,
        "parts_master": sources["pieces"],
        "historique_hebdo": historique,
        "gscpi_mensuel": gscpi,
        "taux_change_mensuel": taux_mensuel,
        "resume_commandes_par_mois": resume,
    }


def controler(tables, attendu):
    """Recette 9 : contrôles qualité avant enregistrement. Le pipeline s'arrête si l'un d'eux échoue."""
    commandes, pieces, historique = tables["commandes_enrichies"], tables["parts_master"], tables["historique_hebdo"]
    gscpi, taux = tables["gscpi_mensuel"], tables["taux_change_mensuel"]
    mois_commandes = commandes[["annee", "mois"]].drop_duplicates()   # les 36 mois de mes commandes

    controles = {
        # commandes
        "commandes : volume": len(commandes) == attendu,
        "commandes : unicité (po_id)": commandes.duplicated(subset=["po_id"]).sum() == 0,
        "commandes : aucune case vide dans criticality_class": commandes["criticality_class"].isna().sum() == 0,
        "commandes : cohérence : réception après commande": (commandes["receipt_date"] >= commandes["order_date"]).all(),
        # parts_master
        "parts_master : volume": len(pieces) == 300,
        "parts_master : unicité (part_id)": pieces.duplicated(subset=["part_id"]).sum() == 0,
        # historique
        "historique : volume": len(historique) == 280800,
        "historique : unicité": historique.duplicated(subset=["site_id", "part_id", "date"]).sum() == 0,
        "historique : cohérence : quantités >= 0": (historique[["consumption_qty", "on_hand_qty", "backorder_qty", "blocked_qty"]] >= 0).all().all(),
        # gscpi et taux de change
        "gscpi : unicité (annee + mois)": gscpi.duplicated(subset=["annee", "mois"]).sum() == 0,
        "taux : volume (36 mois)": len(taux) == 36,
        "taux : unicité (annee + mois)": taux.duplicated(subset=["annee", "mois"]).sum() == 0,
        # croisement
        "croisement : les 36 mois des commandes existent dans le gscpi": len(mois_commandes.merge(gscpi[["annee", "mois"]], on=["annee", "mois"])) == 36,
        "croisement : les 36 mois des commandes existent dans taux": len(mois_commandes.merge(taux[["annee", "mois"]], on=["annee", "mois"])) == 36,
    }
    for nom, resultat in controles.items():
        if resultat:
            journal.info(f"Contrôle OK : {nom}")
        else:
            journal.error(f"Contrôle ÉCHOUÉ : {nom}")
            raise ValueError(f"Contrôle échoué : {nom}. Rien n'a été enregistré.")


def enregistrer(tables):
    """Écrit les résultats dans data/processed/."""
    os.makedirs(PROCESSED, exist_ok=True)
    for nom, table in tables.items():
        table.to_csv(PROCESSED + nom + ".csv", index=False)
        journal.info(f"Enregistrement : {nom}.csv, {len(table)} lignes")


def lancer():
    """Enchaîne toutes les étapes, dans l'ordre."""
    journal.info("Début du pipeline")
    sources = charger()
    attendu = len(sources["commandes"])          # le nombre de commandes d'origine
    sources = nettoyer(sources)
    sources = homogeneiser(sources)
    tables = assembler(sources)
    controler(tables, attendu)
    enregistrer(tables)
    journal.info("Fin du pipeline")


lancer()