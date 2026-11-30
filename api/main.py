"""L'API de mon projet : elle met à disposition les pièces, les commandes et un indicateur de retard d'Airbus Helicopters (données synthétiques)."""
import os
import secrets
from datetime import date

from fastapi import Depends, FastAPI, HTTPException, Query, Security
from fastapi.security import APIKeyHeader

from base import lire

cle_api = APIKeyHeader(name="X-API-Key", auto_error=False)


def verifier_cle(cle: str | None = Security(cle_api)):
    """Refuse toute demande qui n'apporte pas la bonne clé dans l'en-tête X-API-Key."""
    attendue = os.getenv("API_CLE", "")
    if not cle or not attendue or not secrets.compare_digest(cle, attendue):
        raise HTTPException(status_code=401, detail="Clé d'API absente ou incorrecte.")


app = FastAPI(
    title="API Supply Chain Airbus Helicopters",
    description="Met à disposition les pièces, les commandes fournisseurs et un indicateur de retard, pour le tableau de bord Power BI et les notebooks d'analyse. Données synthétiques.",
    version="1.0",
    dependencies=[Depends(verifier_cle)],
)


@app.get("/", tags=["Accueil"], summary="Vérifier que l'API répond")
def accueil():
    return {"message": "Bienvenue sur l'API Supply Chain Airbus Helicopters", "documentation": "/docs"}


# 1. Une route qui renvoie une table de référence : toutes les pièces
@app.get("/pieces", tags=["Référentiel"], summary="Liste des pièces")
def pieces():
    """Renvoie les 300 pièces, avec leur famille, leur criticité, leur coût, leur délai et leur fournisseur."""
    return lire("""SELECT part_id, part_family, criticality_class, unit_cost, lead_time_days,
                          supplier_id_primary, supplier_risk_class
                   FROM pieces ORDER BY part_id""")


# 2. Une ligne précise, ou 404
@app.get("/pieces/{code}", tags=["Référentiel"], summary="Une pièce")
def une_piece(code: str):
    """Renvoie la fiche d'une pièce à partir de son numéro (par exemple P00001), ou une erreur 404 si elle n'existe pas."""
    resultat = lire("""SELECT part_id, part_family, criticality_class, unit_cost, lead_time_days,
                              supplier_id_primary, supplier_risk_class
                       FROM pieces WHERE part_id = :code""", code=code)
    if not resultat:
        raise HTTPException(status_code=404, detail=f"{code} inconnue.")
    return resultat[0]


# 3. Des lignes filtrées : chaque filtre est facultatif
@app.get("/commandes", tags=["Données"], summary="Commandes fournisseurs")
def commandes(
    debut: date | None = Query(None, description="Première date de commande, au format AAAA-MM-JJ"),
    fin: date | None = Query(None, description="Dernière date de commande, au format AAAA-MM-JJ"),
    limite: int = Query(100, ge=1, le=1000, description="Nombre maximum de commandes renvoyées (100 par défaut, 1000 au plus)"),
):
    """Renvoie des commandes, de la plus ancienne à la plus récente. Tous les filtres sont facultatifs."""
    return lire("""
        SELECT po_id, part_id, supplier_id, site_id, order_date, promised_date, receipt_date,
               ordered_qty, received_qty
        FROM commandes
        WHERE (:debut IS NULL OR order_date >= :debut)
          AND (:fin IS NULL OR order_date <= :fin)
        ORDER BY order_date, po_id
        LIMIT :limite
    """, debut=debut, fin=fin, limite=limite)


# 4. Un indicateur de ma fiche projet, calculé en SQL : retards par criticité
@app.get("/kpi/retards-par-criticite", tags=["Indicateurs"], summary="Retards de livraison par criticité")
def retards_par_criticite():
    """Pour chaque classe de criticité (A, B, C) : le nombre de commandes, l'écart moyen en jours entre la date de réception
    et la date promise (positif = en retard), et le pourcentage de commandes livrées à l'heure (à la date promise ou avant)."""
    return lire("""
        SELECT p.criticality_class AS criticite,
               COUNT(*) AS nb_commandes,
               ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS ecart_moyen_jours,
               ROUND(100 * AVG(c.receipt_date <= c.promised_date), 1) AS taux_a_l_heure_pct
        FROM commandes c
        JOIN pieces p ON c.part_id = p.part_id
        GROUP BY p.criticality_class
        ORDER BY p.criticality_class
    """)