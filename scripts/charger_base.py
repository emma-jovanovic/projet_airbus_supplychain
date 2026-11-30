"""Remplit ma base MySQL à partir de mes données préparées (séquence 5).

À lancer depuis le dossier notebooks/ :  %run ../scripts/charger_base.py
Ce script reconstruit la base de zéro : il supprime l'ancienne base, recrée les 5 tables,
les remplit (les tables parentes d'abord), puis contrôle le résultat.
"""
import os
import sys
import logging

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text, URL

PROCESSED = "../data/processed/"                       # mes fichiers préparés
SQL = "../sql/"                                        # mon fichier SQL
NOM_BASE = "airbus_supplychain"                        # le nom de ma base

# Le journal : chaque message s'affiche sous la cellule et s'ajoute au fichier base.log
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
    handlers=[logging.FileHandler("../base.log", encoding="utf-8"), logging.StreamHandler(sys.stdout)],
    force=True,
)
journal = logging.getLogger("base")


def connecter(nom_base=None):
    """Crée la connexion à MySQL. Le mot de passe est lu dans le fichier .env, jamais écrit ici."""
    load_dotenv("../.env")
    url = URL.create("mysql+pymysql", username=os.getenv("MYSQL_UTILISATEUR"), password=os.getenv("MYSQL_MOT_DE_PASSE"),
                     host="localhost", port=3306, database=nom_base)
    return create_engine(url)


def executer_sql(moteur, chemin):
    """Exécute un fichier .sql, instruction par instruction."""
    with open(chemin, encoding="utf-8") as fichier:
        lignes = [ligne for ligne in fichier if not ligne.strip().startswith("--")]
    instructions = [i.strip() for i in "".join(lignes).split(";") if i.strip()]
    with moteur.begin() as connexion:
        for instruction in instructions:
            connexion.execute(text(instruction))
    return len(instructions)


def creer_tables():
    """Supprime l'ancienne base et crée les 5 tables vides, avec leurs règles."""
    nombre = executer_sql(connecter(), SQL + "creer_base.sql")
    journal.info(f"Base {NOM_BASE} créée : {nombre} instructions SQL exécutées")


def charger(base):
    """Les tables parentes d'abord, puis les tables enfants, puis les deux indices externes."""
    # 1. La table parente : pieces (je garde exactement les 7 colonnes de la table)
    pieces = pd.read_csv(PROCESSED + "parts_master.csv")
    pieces = pieces[["part_id", "part_family", "criticality_class", "unit_cost", "lead_time_days", "supplier_id_primary", "supplier_risk_class"]]
    pieces.to_sql("pieces", base, if_exists="append", index=False)           # append, jamais replace
    journal.info(f"pieces : {len(pieces)} lignes envoyées")

    # 2. Les tables enfants : elles renvoient à pieces par part_id
    commandes = pd.read_csv(PROCESSED + "commandes_enrichies.csv", parse_dates=["order_date", "promised_date", "receipt_date"])
    commandes = commandes[["po_id", "part_id", "supplier_id", "site_id", "order_date", "promised_date", "receipt_date", "ordered_qty", "received_qty", "annee", "mois"]]
    commandes.to_sql("commandes", base, if_exists="append", index=False)
    journal.info(f"commandes : {len(commandes)} lignes envoyées")

    historique = pd.read_csv(PROCESSED + "historique_hebdo.csv", parse_dates=["date"])
    historique = historique[["part_id", "site_id", "date", "consumption_qty", "on_hand_qty", "backorder_qty", "annee", "mois"]]
    historique.to_sql("historique_hebdo", base, if_exists="append", index=False, chunksize=10000)
    journal.info(f"historique_hebdo : {len(historique)} lignes envoyées")

    # 3. Les deux indices externes : ils ne dépendent d'aucune pièce
    gscpi = pd.read_csv(PROCESSED + "gscpi_mensuel.csv", parse_dates=["date"])
    gscpi.to_sql("gscpi_mensuel", base, if_exists="append", index=False)
    journal.info(f"gscpi_mensuel : {len(gscpi)} lignes envoyées")

    taux = pd.read_csv(PROCESSED + "taux_change_mensuel.csv")
    taux.to_sql("taux_change_mensuel", base, if_exists="append", index=False)
    journal.info(f"taux_change_mensuel : {len(taux)} lignes envoyées")

    return {"pieces": pieces, "commandes": commandes, "historique": historique, "gscpi": gscpi, "taux": taux}


def compter(base, requete):
    return pd.read_sql(requete, base).iloc[0, 0]


def controler(base, tables):
    """Contrôles après import. Le script s'arrête si l'un d'eux échoue."""
    pieces, commandes, historique = tables["pieces"], tables["commandes"], tables["historique"]
    gscpi, taux = tables["gscpi"], tables["taux"]
    controles = {
        # volume : autant de lignes dans la base que dans mes fichiers
        "volume : pieces": compter(base, "SELECT COUNT(*) FROM pieces") == len(pieces),
        "volume : commandes": compter(base, "SELECT COUNT(*) FROM commandes") == len(commandes),
        "volume : historique_hebdo": compter(base, "SELECT COUNT(*) FROM historique_hebdo") == len(historique),
        "volume : gscpi_mensuel": compter(base, "SELECT COUNT(*) FROM gscpi_mensuel") == len(gscpi),
        "volume : taux_change_mensuel": compter(base, "SELECT COUNT(*) FROM taux_change_mensuel") == len(taux),
        # intégrité : aucune commande ni ligne d'historique sans sa pièce
        "intégrité : aucune commande sans pièce": compter(base, """SELECT COUNT(*) FROM commandes c
                                                                  LEFT JOIN pieces p ON c.part_id = p.part_id
                                                                  WHERE p.part_id IS NULL""") == 0,
        "intégrité : aucun historique sans pièce": compter(base, """SELECT COUNT(*) FROM historique_hebdo h
                                                                   LEFT JOIN pieces p ON h.part_id = p.part_id
                                                                   WHERE p.part_id IS NULL""") == 0,
        # cohérence : les totaux de la base sont ceux de mes fichiers
        "cohérence : même total de quantités commandées": compter(base, "SELECT SUM(ordered_qty) FROM commandes") == commandes["ordered_qty"].sum(),
        "cohérence : même total de pièces en attente": compter(base, "SELECT SUM(backorder_qty) FROM historique_hebdo") == historique["backorder_qty"].sum(),
        "cohérence : mêmes dates de commande (première date)": compter(base, "SELECT MIN(order_date) FROM commandes") == commandes["order_date"].min().date(),
        # croisement : un seul taux par mois, sur les 36 mois de mes données
        "croisement : un seul taux par mois, 36 mois": compter(base, "SELECT COUNT(*) FROM taux_change_mensuel WHERE annee BETWEEN 2022 AND 2024") == 36,
    }
    for nom, resultat in controles.items():
        if resultat:
            journal.info(f"Contrôle OK : {nom}")
        else:
            journal.error(f"Contrôle ÉCHOUÉ : {nom}")
            raise ValueError(f"Contrôle échoué : {nom}")


def lancer():
    """Enchaîne toutes les étapes, dans l'ordre."""
    journal.info("Début du chargement de la base")
    creer_tables()
    base = connecter(NOM_BASE)
    tables = charger(base)
    controler(base, tables)
    journal.info(f"Fin : la base {NOM_BASE} est prête")


lancer()