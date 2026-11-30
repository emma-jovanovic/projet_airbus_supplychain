"""La connexion de l'API à la base airbus_supplychain, avec le compte analyste : lecture seule."""
import os
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import create_engine, text, URL

load_dotenv(Path(__file__).resolve().parent.parent / ".env")      # le fichier .env, à la racine du projet

moteur = create_engine(
    URL.create(
        "mysql+pymysql",
        username="analyste",                                       # le compte créé en séquence 5 : il ne peut que lire
        password=os.getenv("MYSQL_ANALYSTE_MOT_DE_PASSE"),
        host="localhost",
        port=3306,
        database="airbus_supplychain",                                    # ✏️ le nom de ta base
    ),
    pool_pre_ping=True,
)


def lire(requete, **parametres):
    """Exécute une requête SELECT et renvoie une liste de lignes, chacune sous forme de dictionnaire.

    Les valeurs envoyées par l'utilisateur passent par les parametres (:nom dans la requête),
    jamais collées dans le texte SQL : c'est ce qui protège la base des injections SQL.
    """
    with moteur.connect() as connexion:
        return [dict(ligne) for ligne in connexion.execute(text(requete), parametres).mappings()]
