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
	commandes;
    
-- Lecture : Sur 29 666 commandes, 55,8 % arrivent en retard (retard moyen de 1,18 jour), dont 22,1 % avec 4 jours ou plus et 11,3 % en quantité incomplète.

-- Question: Quelle est la répartition des commandes selon l'ampleur de l'avance ou du retard ?  --
    
SELECT 
    CASE
        WHEN DATEDIFF(receipt_date, promised_date) < 0 THEN 'En avance'
        WHEN DATEDIFF(receipt_date, promised_date) = 0 THEN 'A la date promise'
        WHEN DATEDIFF(receipt_date, promised_date) BETWEEN 1 AND 3 THEN 'Retard leger (1-3j)'
        ELSE 'Retard important (>=4j)'
    END AS repartition_commandes,
    COUNT(*) AS nombre_commandes,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM commandes), 2) AS pct_commandes,
    ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 1) AS ecart_moyen_jours
FROM 
    commandes
GROUP BY 
    repartition_commandes
ORDER BY 
	MIN(DATEDIFF(receipt_date, promised_date));      
    
-- Lecture : Les retards légers (1 à 3 jours, 33,74 %) et les avances (32,21 %) dominent, tandis que les retards importants (>= 4 jours) représentent 22,11 % des commandes.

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
GROUP BY 
	annee, 
    mois
ORDER BY
	annee,
    mois;

-- Lecture : Sur les 36 mois (2022-2024), la série reste relativement stable autour de 53 % à 60 % de retard et 0,9 à 1,4 jour de retard moyen.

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
-- Lecture : La performance annuelle est quasi constante de 2022 à 2024 (retard moyen de 1,16 à 1,19 jour et 44 % à l'heure), signe d'un phénomène structurel.

-- Question : quels sont les 3 mois où le retard moyen est le plus élevé ?
SELECT
  annee, mois,
  COUNT(*) AS nombre_commandes,
  ROUND(AVG(DATEDIFF(receipt_date, promised_date)), 2) AS retard_moyen_jours,
  ROUND(100 * AVG(receipt_date <= promised_date), 1) AS pct_commande_ok
FROM commandes
GROUP BY annee, mois
ORDER BY retard_moyen_jours DESC       
LIMIT 3;                                
-- Lecture : Les pires retards moyens mensuels vont de 1,30 à 1,39 jour, avec un pic en octobre 2024 (1,39 jour) suivi d'avril 2023 et avril 2022 (1,30 jour).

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
-- Lecture : Les retards moyens les plus faibles se situent entre 0,92 et 1,07 jour, menés par décembre 2022 (0,92 jour), juin 2022 (1,05 jour) et décembre 2024 (1,07 jour).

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
-- Lecture : Cette requête isole les 3 mois présentant la plus forte part de commandes livrées en quantité incomplète (août, mars et octobre 2022)
    
/* II. Quelles sont les caractéristiques des pièces qui sont en retard */
-- Question : quels types de criticité de pièces sont-ils le plus en retard ? -- 	

SELECT criticality_class, COUNT(*) FROM pieces GROUP BY criticality_class;
-- Lecture : Cette requête donne la répartition des pièces par classe de criticité A, B, C dans le référentiel (C représente la plus grande partie avec 157 pièces)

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
-- Lecture : Les taux de retard sont homogènes selon la criticité (54,5 % à 56,9 % et 1,1 à 1,2 jour), les pièces A n'étant pas particulièrement plus en retard.
	
-- Question : quelles familles de pièces sont-elles le plus en retard ? -- 	

SELECT part_family, COUNT(*) FROM pieces GROUP BY part_family;
-- Lecture : Cette requête dénombre les références pièces par famille technique dans la table pieces.

SELECT
    p.part_family,
    COUNT(DISTINCT p.part_id) AS nombre_pieces,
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
-- Lecture : La famille Cabin est la plus touchée (60,2 % de retard, 1,5 jour), tandis que LandingGear (52,4 %, 0,9 jour) et Electrical (53,6 %, 1,0 jour) s'en sortent le mieux.

-- Question : les pièces liées à un fournisseur risqué ont-elles plus de retards ? -- 

SELECT supplier_risk_class, COUNT(*) FROM pieces GROUP BY supplier_risk_class;
-- Lecture : Cette requête montre la répartition des pièces selon la classe de risque fournisseur.

SELECT
    p.supplier_risk_class,
    COUNT(DISTINCT p.part_id) AS nombre_pieces,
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
-- Lecture : Le risque fournisseur est un facteur très discriminant : 96,4 % de retard (6,1 jours) pour High, 68,6 % (2,0 jours) pour Medium et 42,9 % (0,2 jour) pour Low.

-- Question : Les pièces avec un long délai théorique (lead_time_days) subissent-elles plus de retards ? -- 	

SELECT
    CASE
        WHEN p.lead_time_days <= 35 THEN '1. Court (<= 35j)'
        WHEN p.lead_time_days <= 45 THEN '2. Moyen (36-45j)'
        ELSE '3. Long (> 45j)'
    END AS categorie_delai,
    COUNT(DISTINCT p.part_id) AS nombre_pieces,
    COUNT(*) AS nombre_commandes,
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 1) AS retard_moyen_jours
FROM commandes c
JOIN pieces p ON c.part_id = p.part_id
WHERE c.receipt_date IS NOT NULL AND c.promised_date IS NOT NULL
GROUP BY categorie_delai
ORDER BY categorie_delai;
-- Lecture : Le retard augmente nettement avec le délai théorique, passant de 38,0 % (0,1 jour) en délai court à 67,2 % (2,1 jours) au-delà de 45 jours.

-- Question : Comment se combinent le risque fournisseur et le délai théorique (les 2 facteurs différenciants) sur les retards ? --

SELECT
    p.supplier_risk_class,                                                        -- classe de risque fournisseur (Low, Medium, High)
    CASE
        WHEN p.lead_time_days <= 35 THEN '1. Court (<= 35j)'                      -- cycle d'approvisionnement court
        WHEN p.lead_time_days <= 45 THEN '2. Moyen (36-45j)'                      -- cycle intermédiaire
        ELSE '3. Long (> 45j)'                                                    -- cycle long (pièces complexes / long transport)
    END AS categorie_delai,
    COUNT(*) AS nombre_commandes,                                                 -- volume de commandes sur ce croisement
    COUNT(DISTINCT p.part_id) AS nombre_pieces,                                   -- volume de pièces sur ce croisement
    ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,        -- % de commandes reçues après la date promise
    ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS retard_moyen_jours, -- retard moyen en jours
    ROUND(100.0 * AVG(DATEDIFF(c.receipt_date, c.promised_date) >= 4), 1) AS pct_retard_4j, -- % de retards importants (>= 4 jours)
    ROUND(100.0 * AVG(c.received_qty < c.ordered_qty), 1) AS pct_commandes_incompletes -- % de livraisons partielles
FROM commandes c
JOIN pieces p
    ON c.part_id = p.part_id                                                      -- jointure pour récupérer le risque et le délai théorique
GROUP BY 
	p.supplier_risk_class, 
    categorie_delai                                   
	ORDER BY pct_retard DESC;                                                 
-- Lecture : Seul le risque fournisseur différencie les retards, à risque égal, la durée du cycle change presque rien Low : 42 à 44 %, Medium : 68 à 69 %), alors qu'à cycle égal (« Long »), l'écart entre Low (43 %) et Medium (69 %) reste énorme.

/* III. L'impact des facteurs externes */

-- Dans quelle tranche se situe le GSCPI pendant mes 36 mois de commandes ?
SELECT 
	MIN(gscpi) AS gscpi_min, 
	MAX(gscpi) AS gscpi_max, 
    ROUND(AVG(gscpi), 2) AS gscpi_moyen, 
    COUNT(*) AS nombre_mois
FROM 
	gscpi_mensuel
WHERE 
	annee BETWEEN 2022 AND 2024;
-- Lecture : Sur les 36 mois (2022-2024), le GSCPI varie entre -1.56 et un maximum de 3.72, avec une moyenne de 0.43

-- Question : Les retards suivent-ils les tensions mondiales ? -- 
SELECT
    CASE
        WHEN g.gscpi < 0 THEN '1. Tension faible (< 0)'                           
        WHEN g.gscpi <= 1 THEN '2. Tension modérée (0 à 1)'                       
        ELSE '3. Forte tension (> 1)'                                             
    END AS niveau_gscpi,
    COUNT(DISTINCT g.date) AS nombre_mois,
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
-- Lecture : Aucune corrélation entre le GSCPI et les retards (55,7 % à 56,0 % de retard, ~1,16 à 1,20 jour), ce qui reflète la limite d'un jeu de données synthétique.           

-- Question: Le risque fournisseur pèse-t-il autant quand les tensions montent ? -- 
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
-- Lecture : À l'intérieur de chaque tranche GSCPI, les retards restent dictés par le risque fournisseur (~43 % en Low, ~68-69 % en Medium, > 91 % en High).                                 

-- Question : Dans quelle tranche se situe le taux EUR/USD sur mes 36 mois ? --

SELECT
    COUNT(*) AS nb_mois,                                                  
    MIN(taux_eur_usd_moyen) AS taux_min,                                  -- taux EUR/USD le plus bas
    MAX(taux_eur_usd_moyen) AS taux_max,                                  -- taux EUR/USD le plus haut
    ROUND(AVG(taux_eur_usd_moyen), 4) AS taux_moyen                       -- moyenne globale du taux EUR/USD
FROM taux_change_mensuel;
-- Lecture : Sur les 36 mois, le taux EUR/USD varie de 0,9831 à 1,1338 pour une moyenne de 1,0729.


/* IV. Synthèse - Quelles pièces surveiller en priorité ? */

-- Question : quels fournisseurs ont le plus de commandes en retard ?
SELECT
  p.supplier_id_primary AS fournisseur,
  p.supplier_risk_class,
  COUNT(DISTINCT p.part_id) AS nombre_pieces,
  COUNT(*) AS nombre_commandes,
  ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
  ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS retard_moyen_jours
FROM commandes c
JOIN pieces p ON c.part_id = p.part_id
GROUP BY p.supplier_id_primary, p.supplier_risk_class
ORDER BY pct_retard DESC;
-- Lecture : 7 fournisseurs principaux ressortent: 1 fournisseur à risque élevé, 19 à risque moyen (66 à 74 % de retard), 20 à risque faible (39 à 47 %).

-- Question : Quelles références (part_id) avec un au moins 70% de commandes en retard surveiller en priorité ? --
SELECT
  CASE
    WHEN p.supplier_risk_class = 'High' THEN '1. Urgent'                                      -- (fournisseur a risque eleve
    WHEN p.supplier_risk_class = 'Medium' AND p.criticality_class = 'A' THEN '2. Prioritaire' -- (piece critique A, risque moyen)
    ELSE '3. Sous surveillance'
  END AS niveau_priorite,                                                                      -- le niveau d'urgence, de 1 à 3
  p.part_id,
  p.part_family,
  p.criticality_class,
  p.supplier_id_primary AS fournisseur,
  p.supplier_risk_class,
  COUNT(*) AS nombre_commandes,
  ROUND(100.0 * AVG(c.receipt_date > c.promised_date), 1) AS pct_retard,
  ROUND(AVG(DATEDIFF(c.receipt_date, c.promised_date)), 2) AS retard_moyen_jours,
  ROUND(100.0 * AVG(DATEDIFF(c.receipt_date, c.promised_date) >= 4), 1) AS pct_retard_4j,
  ROUND(100.0 * AVG(c.received_qty < c.ordered_qty), 1) AS pct_commandes_incompletes
FROM 
	commandes c
	JOIN pieces p ON c.part_id = p.part_id
GROUP BY 
	p.part_id, 
	p.part_family, 
    p.criticality_class, 
	p.supplier_id_primary, 
    p.supplier_risk_class
HAVING AVG(c.receipt_date > c.promised_date) >= 0.70       -- au moins 70 % de commandes en retard
   AND COUNT(*) >= 10           -- sécurité : au moins 10 commandes
ORDER BY 
	niveau_priorite, pct_retard DESC;
-- Lecture : 60 références sont dans cette liste de surveillance prioritaire (7 en risque High à 94,4-98,1 % de retard et 5,57-6,60 j de retard moyen sur 82-100 j de délai, 52 en risque Medium à 70,1-86,7 % de retard et 1,82-3,03 j moyen, plus 1 référence Low P00015 à 73,1 % et 1,62 j).


-- Question : Les 60 pièces prioritaires ont-elles plus de ruptures (backorder_qty > 0) que les autres ? --
SELECT
    CASE
        WHEN h.part_id IN (
            SELECT p.part_id
            FROM commandes c
            JOIN pieces p ON c.part_id = p.part_id
            GROUP BY p.part_id
            HAVING AVG(DATEDIFF(c.receipt_date, c.promised_date)) >= 1.0
               AND COUNT(*) >= 10
               AND AVG(c.receipt_date > c.promised_date) >= 0.70
        ) THEN '1. Pièces prioritaires'
        ELSE '2. Autres pièces'
    END AS groupe_pieces,                                                -- sépare les 60 pièces prioritaires du reste des pièces
    COUNT(*) AS nb_lignes_hebdo,
    ROUND(100.0 * AVG(h.backorder_qty > 0), 1) AS pct_backorder,        -- % de lignes hebdomadaires avec au moins un backorder
    ROUND(AVG(h.backorder_qty), 2) AS backorder_moyen
FROM historique_hebdo h
GROUP BY groupe_pieces
ORDER BY groupe_pieces;
-- Lecture : Les 60 pièces prioritaires affichent un taux de backorder légèrement plus faible que les autres pièces (0,1 % contre 1,0 % sur 56 160 vs 224 640 lignes hebdo, et 0,00 vs 0,03 en moyenne).


-- Question : les ruptures suivent-elles les retards ? (selon le risque du fournisseur)
SELECT
  p.supplier_risk_class,
  COUNT(*) AS nombre_semaines,
  ROUND(AVG(h.on_hand_qty), 1) AS stock_moyen,
  ROUND(AVG(h.on_hand_qty) / AVG(h.consumption_qty), 1) AS semaines_de_couverture,   -- stock moyen / consommation moyenne par semaine
  ROUND(100.0 * AVG(h.backorder_qty > 0), 2) AS pct_semaines_rupture
FROM historique_hebdo h
JOIN pieces p ON h.part_id = p.part_id
GROUP BY p.supplier_risk_class
ORDER BY FIELD(p.supplier_risk_class, 'High', 'Medium', 'Low');
-- Lecture : Les ruptures ne suivent pas les retards (0,00 % en High, 0,08 % en Medium, 1,50 % en Low), car le stock moyen et la couverture augmentent fortement avec le risque (70,6 unités / 36,0 sem. en High contre 18,1 unités / 8,4 sem. en Low).