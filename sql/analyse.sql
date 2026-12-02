/* I. Ponctualité des livraisons et évolution dans le temps */

-- Question : Comment se passent les livraisons sur l'ensemble des commandes fournisseurs ?
SELECT
  COUNT(*) AS nombre_commandes,                                                          -- le nombre de commandes
  ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours,            -- le retard moyen, en jours
  MAX(DATEDIFF(receipt_date, promised_date)) AS plus_grand_retard_jours,                 -- le plus grand retard
  MIN(DATEDIFF(receipt_date, promised_date)) AS plus_grande_avance_jours,                -- la plus grande avance (négative)
  ROUND(100 * AVG(receipt_date <= promised_date), 1) AS pct_commande_ok,                 -- % de commandes reçues à la date promise ou avant
  ROUND(100 * AVG(receipt_date > promised_date), 1) AS pct_commande_retard,              -- % de commandes reçues après la date promise
  ROUND(100 * AVG(DATEDIFF(receipt_date, promised_date) >= 4), 1) AS pct_retard_4j,      -- % de commandes reçues avec 4 jours de retard ou plus
  ROUND(100 * AVG(received_qty < ordered_qty), 1) AS pct_commandes_incompletes           -- % de commandes reçues en quantité inférieure à la commande
FROM 
	commandes
WHERE 
	receipt_date IS NOT NULL AND promised_date IS NOT NULL;

-- Question: Quelle est la répartition des commandes selon l'ampleur de l'avance ou du retard ?  --
    
SELECT 
    CASE
        WHEN DATEDIFF(receipt_date, promised_date) < 0 THEN 'En avance'
        WHEN DATEDIFF(receipt_date, promised_date) = 0 THEN 'A la date promise'
        WHEN DATEDIFF(receipt_date, promised_date) BETWEEN 1 AND 3 THEN 'Retard leger'
        ELSE 'Retard important'
    END AS repartition_commandes,
    COUNT(*) AS nombre_commandes,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM commandes), 2) AS pct_commandes,
    ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 1) AS ecart_moyen_jours
FROM 
    commandes
WHERE 
	receipt_date IS NOT NULL AND promised_date IS NOT NULL
GROUP BY 
    repartition_commandes
ORDER BY 
	repartition_commandes;

-- Question : Comment évoluent ces livraisons au fil des années/mois ?
SELECT
	annee,
    mois,
	COUNT(*) AS nombre_commandes,                                                          -- le nombre de commandes
	ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours,            -- le retard moyen, en jours
	MAX(DATEDIFF(receipt_date, promised_date)) AS plus_grand_retard_jours,                 -- le plus grand retard
	MIN(DATEDIFF(receipt_date, promised_date)) AS plus_grande_avance_jours,                -- la plus grande avance (négative)
	ROUND(100 * AVG(receipt_date <= promised_date), 1) AS pct_commande_ok,                 -- % de commandes reçues à la date promise ou avant
	ROUND(100 * AVG(receipt_date > promised_date), 1) AS pct_commande_retard,              -- % de commandes reçues après la date promise
	ROUND(100 * AVG(DATEDIFF(receipt_date, promised_date) >= 4), 1) AS pct_retard_4j,      -- % de commandes reçues avec 4 jours de retard ou plus
	ROUND(100 * AVG(received_qty < ordered_qty), 1) AS pct_commandes_incompletes           -- % de commandes reçues en quantité inférieure à la commande
FROM 
	commandes
WHERE 
	receipt_date IS NOT NULL AND promised_date IS NOT NULL
GROUP BY 
	annee, 
    mois
ORDER BY
	annee,
    mois;
    
-- Question : la situation évolue-t-elle d'une année à l'autre ?
SELECT
  annee,
  COUNT(*) AS nombre_commandes,
  ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours,
  ROUND(100 * AVG(receipt_date <= promised_date), 1) AS pct_commande_ok,
  ROUND(100 * AVG(DATEDIFF(receipt_date, promised_date) >= 4), 1) AS pct_retard_4j
FROM commandes
GROUP BY annee
ORDER BY annee;

-- Question : quels sont les 3 mois où le retard moyen est le plus élevé ?
SELECT
  annee, mois,
  COUNT(*) AS nombre_commandes,
  ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours,
  ROUND(100 * AVG(receipt_date <= promised_date), 1) AS pct_commande_ok
FROM commandes
GROUP BY annee, mois
ORDER BY retard_moyen_jours DESC       -- du plus grand retard au plus petit
LIMIT 3;                                -- je garde les 3 premiers

-- Question : quels sont les 3 mois où le retard moyen est le plus petit ?
SELECT
  annee, mois,
  COUNT(*) AS nombre_commandes,
  ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours,
  ROUND(100 * AVG(receipt_date <= promised_date), 1) AS pct_commande_ok
FROM commandes
GROUP BY annee, mois
ORDER BY retard_moyen_jours ASC       -- du plus petit retard au plus grand
LIMIT 3;                                -- je garde les 3 premiers

-- Question : quels mois ont le plus de commandes incomplètes ?
SELECT 
	annee, mois, 
		ROUND(100 * AVG(received_qty < ordered_qty), 1) AS pct_commandes_incompletes,
        COUNT(*) AS nombre_commandes,
        ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours
FROM commandes
GROUP BY annee, mois
ORDER BY pct_commandes_incompletes DESC
LIMIT 3;
    
/* II. Quelles sont les charactéristiques des pièces qui sont en retard */
-- Question : quels types de criticité de pièces sont-ils le plus en retard ? -- 	

SELECT criticality_class, COUNT(*) FROM pieces GROUP BY criticality_class;

SELECT
    p.criticality_class,
    COUNT(*) AS nombre_commandes,
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 1) AS retard_moyen_jours
FROM commandes c
JOIN pieces p
    ON c.part_id = p.part_id
WHERE c.receipt_date IS NOT NULL
  AND c.promised_date IS NOT NULL
GROUP BY p.criticality_class
ORDER BY pct_retard DESC;
	
-- Question : quelles familles de pièces sont-elles le plus en retard ? -- 	

SELECT part_family, COUNT(*) FROM pieces GROUP BY part_family;

SELECT
    p.part_family,
    COUNT(*) AS nombre_commandes,
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 1) AS retard_moyen_jours
FROM commandes c
JOIN pieces p
    ON c.part_id = p.part_id
WHERE c.receipt_date IS NOT NULL
  AND c.promised_date IS NOT NULL
GROUP BY p.part_family
ORDER BY pct_retard DESC;

-- Question : les pièces liées à un fournisseur risqué ont-elles plus de retards ? -- 

SELECT supplier_risk_class, COUNT(*) FROM pieces GROUP BY supplier_risk_class;

SELECT
    p.supplier_risk_class,
    COUNT(*) AS nombre_commandes,
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 1) AS retard_moyen_jours
FROM commandes c
JOIN pieces AS p
    ON c.part_id = p.part_id
WHERE c.receipt_date IS NOT NULL
  AND c.promised_date IS NOT NULL
GROUP BY p.supplier_risk_class
ORDER BY pct_retard DESC;

-- Question : Les pièces avec un long délai théorique (lead_time_days) subissent-elles plus de retards ? -- 	

SELECT
    CASE
        WHEN p.lead_time_days <= 15 THEN '1. Court (<= 15j)'
        WHEN p.lead_time_days <= 45 THEN '2. Moyen (16-45j)'
        ELSE '3. Long (> 45j)'
    END AS categorie_delai,
    COUNT(*) AS nombre_commandes,
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 1) AS retard_moyen_jours
FROM commandes c
JOIN pieces p ON c.part_id = p.part_id
WHERE c.receipt_date IS NOT NULL AND c.promised_date IS NOT NULL
GROUP BY categorie_delai
ORDER BY categorie_delai;

/* III. L'impact des facteurs externes */
-- Question : Les retards suivent-ils les tensions mondiales ? -- 

SELECT MIN(gscpi), MAX(gscpi), AVG(gscpi) FROM gscpi_mensuel;

/* III. L'impact des facteurs externes */
-- Question : Les retards suivent-ils les tensions mondiales ? --

SELECT
    CASE
        WHEN g.gscpi < 0 THEN '1. Tension faible (< 0)'                           
        WHEN g.gscpi <= 1 THEN '2. Tension modérée (0 à 1)'                       
        ELSE '3. Forte tension (> 1)'                                             
    END AS niveau_gscpi,
    ROUND(AVG(g.gscpi), 2) AS gscpi_moyen,                                                   -- le niveau moyen de l'indice GSCPI dans la tranche
    COUNT(*) AS nombre_commandes,                                                            -- le nombre de commandes par tranche gscpi
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS retard_moyen_jours,          -- le retard moyen, en jours
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,                   -- % de commandes reçues après la date promise
    ROUND(100.0 * AVG(DATEDIFF(c.receipt_date, c.promised_date) >= 4), 1) AS pct_retard_4j,  -- croisement avec les retards importants >=4
    ROUND(100.0 * AVG(c.received_qty < c.ordered_qty), 1) AS pct_commandes_incompletes       -- % des commandes incomplètes
FROM commandes c
JOIN gscpi_mensuel g
    ON c.annee = g.annee                                                          
   AND c.mois = g.mois                                                            
   WHERE c.receipt_date IS NOT NULL
  AND c.promised_date IS NOT NULL                                                 
GROUP BY niveau_gscpi                                                                                                                           
ORDER BY niveau_gscpi;               

-- On va regarder ici selon le risque fournisseur -- 
SELECT
    CASE
        WHEN g.gscpi < 0 THEN '1. Tension faible (< 0)'                           
        WHEN g.gscpi <= 1 THEN '2. Tension modérée (0 à 1)'                       
        ELSE '3. Forte tension (> 1)'                                             
    END AS niveau_gscpi,
    p.supplier_risk_class,                                                        -- classe de risque du fournisseur
    COUNT(*) AS nombre_commandes,                                                 
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,        
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS retard_moyen_jours, 
    ROUND(100.0 * AVG(DATEDIFF(c.receipt_date, c.promised_date) >= 4), 1) AS pct_retard_4j,  
    ROUND(100.0 * AVG(c.received_qty < c.ordered_qty), 1) AS pct_commandes_incompletes       
FROM commandes c
JOIN gscpi_mensuel g
    ON c.annee = g.annee                                                          
   AND c.mois = g.mois                                                            
JOIN pieces p
    ON c.part_id = p.part_id                                                      
WHERE c.receipt_date IS NOT NULL
  AND c.promised_date IS NOT NULL                                                 
GROUP BY niveau_gscpi, p.supplier_risk_class                                      
ORDER BY niveau_gscpi, p.supplier_risk_class;                                     

-- Question : Les retards suivent-ils l'évolution des taux de change ? --
-- Étape 1 : Explorer la table des taux de change (valeurs extrêmes et volumétrie) --

-- Question : Les retards suivent-ils l'évolution des taux de change ? --

SELECT
    COUNT(*) AS nb_mois,                                                  
    MIN(taux_eur_usd_moyen) AS taux_min,                                  -- taux EUR/USD le plus bas
    MAX(taux_eur_usd_moyen) AS taux_max,                                  -- taux EUR/USD le plus haut
    ROUND(AVG(taux_eur_usd_moyen), 4) AS taux_moyen                       -- moyenne globale du taux EUR/USD
FROM taux_change_mensuel;

-- Question : Les retards suivent-ils l'évolution des taux de change ? --

SELECT
    CASE
        WHEN t.taux_eur_usd_moyen < 1.05 THEN '1. Euro faible (< 1.05)'             
        WHEN t.taux_eur_usd_moyen <= 1.10 THEN '2. Euro intermédiaire (1.05 à 1.10)' 
        ELSE '3. Euro fort (> 1.10)'                                              
    END AS niveau_taux,
    ROUND(AVG(t.taux_eur_usd_moyen), 4) AS taux_moyen,                            -- taux EUR/USD moyen dans la tranche
    COUNT(*) AS nombre_commandes,                                                 -- le nombre de commandes par tranche
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS retard_moyen_jours, -- le retard moyen, en jours
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,        -- % de commandes reçues après la date promise
    ROUND(100.0 * AVG(DATEDIFF(c.receipt_date, c.promised_date) >= 4), 1) AS pct_retard_4j, -- % de retards importants (>= 4 jours)
    ROUND(100.0 * AVG(c.received_qty < c.ordered_qty), 1) AS pct_commandes_incompletes -- % de commandes incomplètes
FROM commandes c
JOIN taux_change_mensuel t
    ON c.annee = t.annee                                                         
   AND c.mois = t.mois                                                           
WHERE c.receipt_date IS NOT NULL
  AND c.promised_date IS NOT NULL                                                 
GROUP BY niveau_taux                                                              
ORDER BY niveau_taux;                                                            