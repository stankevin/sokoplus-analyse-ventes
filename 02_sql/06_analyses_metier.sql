-- =============================================================================
-- SokoPlus Distribution — Étape SQL 6 : répondre aux questions de la Direction
-- -----------------------------------------------------------------------------
-- « Nos ventes ont fortement progressé en 2026, mais notre rentabilité baisse.
--   Où perdons-nous de la marge, et que faire en 2027 ? »
-- Pour chaque question : la requête, puis le résultat et VOTRE interprétation en commentaire.
-- =============================================================================

-- Q1. CA net, marge brute, taux de marge, panier moyen, clients actifs par année,
--     avec l'évolution en % par rapport à l'année précédente.
-- 💡 une CTE par année, puis LAG(...) OVER (ORDER BY annee)
WITH par_annee AS (
    SELECT
        EXTRACT(YEAR FROM date_commande)::INT  AS annee,
        SUM(ca_net)                            AS ca_net,
        SUM(marge_brute)                       AS marge_brute,
        SUM(marge_brute) / SUM(ca_net)         AS taux_marge,
        SUM(ca_net) / COUNT(DISTINCT commande_id) AS panier_moyen,
        COUNT(DISTINCT client_id)              AS clients_actifs
    FROM clean.fact_ventes
    GROUP BY 1
)
SELECT
    annee,
    ROUND(ca_net)                AS ca_net,
    ROUND(100 * (ca_net / LAG(ca_net) OVER w - 1), 1)             AS evol_ca_pct,
    ROUND(marge_brute)           AS marge_brute,
    ROUND(100 * (marge_brute / LAG(marge_brute) OVER w - 1), 1)   AS evol_marge_pct,
    ROUND(100 * taux_marge, 2)   AS taux_marge_pct,
    ROUND(100 * (taux_marge - LAG(taux_marge) OVER w), 2)         AS evol_taux_points,
    ROUND(panier_moyen, 2)       AS panier_moyen,
    ROUND(100 * (panier_moyen / LAG(panier_moyen) OVER w - 1), 1) AS evol_panier_pct,
    clients_actifs,
    ROUND(100.0 * clients_actifs / LAG(clients_actifs) OVER w - 100, 1) AS evol_clients_pct
FROM par_annee
WINDOW w AS (ORDER BY annee)
ORDER BY annee;


-- Q2. Par pays : taux de marge 2025 vs 2026 côte à côte. Où la baisse est-elle la plus forte ?
-- 💡 SUM(...) FILTER (WHERE date_commande >= '2026-01-01')
WITH par_pays AS (
    SELECT
        cl.pays,
        SUM(f.marge_brute) FILTER (WHERE f.date_commande <  '2026-01-01')
          / NULLIF(SUM(f.ca_net) FILTER (WHERE f.date_commande <  '2026-01-01'), 0) AS taux_2025,
        SUM(f.marge_brute) FILTER (WHERE f.date_commande >= '2026-01-01')
          / NULLIF(SUM(f.ca_net) FILTER (WHERE f.date_commande >= '2026-01-01'), 0) AS taux_2026
    FROM clean.fact_ventes f
    JOIN clean.dim_client cl ON cl.client_id = f.client_id
    GROUP BY cl.pays
)
SELECT
    pays,
    ROUND(100 * taux_2025, 2)               AS taux_marge_2025_pct,
    ROUND(100 * taux_2026, 2)               AS taux_marge_2026_pct,
    ROUND(100 * (taux_2026 - taux_2025), 2) AS evolution_points
FROM par_pays
ORDER BY evolution_points;   -- la plus forte baisse en premier


-- Q3. Piste n°1 — les remises : taux de remise par pays, canal et semestre.
--     N'affichez que les combinaisons au-dessus de 8 %.
-- 💡 taux de remise = SUM(montant_remise) / SUM(ca_brut) ; HAVING
SELECT
    cl.pays,
    f.canal,
    TO_CHAR(f.date_commande, 'YYYY')
        || CASE WHEN EXTRACT(MONTH FROM f.date_commande) <= 6 THEN '-S1' ELSE '-S2' END AS semestre,
    ROUND(100 * SUM(f.montant_remise) / SUM(f.ca_brut), 2) AS taux_remise_pct,
    ROUND(SUM(f.montant_remise))                           AS montant_remises,
    ROUND(SUM(f.ca_brut))                                  AS ca_brut
FROM clean.fact_ventes f
JOIN clean.dim_client cl ON cl.client_id = f.client_id
GROUP BY cl.pays, f.canal, semestre
HAVING SUM(f.montant_remise) / SUM(f.ca_brut) > 0.08
ORDER BY taux_remise_pct DESC;


-- Q4. Piste n°2 — les coûts : taux de marge par catégorie et par trimestre.
--     Quelle catégorie décroche, et à partir de quand ?
-- 💡 TO_CHAR(date_commande, 'YYYY-"T"Q')
SELECT
    p.categorie,
    TO_CHAR(f.date_commande, 'YYYY-"T"Q')                  AS trimestre,
    ROUND(100 * SUM(f.marge_brute) / SUM(f.ca_net), 2)     AS taux_marge_pct,
    ROUND(SUM(f.ca_net))                                   AS ca_net
FROM clean.fact_ventes f
JOIN clean.dim_produit p ON p.produit_id = f.produit_id
GROUP BY p.categorie, trimestre
ORDER BY p.categorie, trimestre;


-- Q5. Tendance mensuelle : CA net, cumul annuel et moyenne mobile sur 3 mois.
-- 💡 SUM(...) OVER (PARTITION BY année ORDER BY mois) ; AVG(...) OVER (ORDER BY mois ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)
WITH mensuel AS (
    SELECT
        DATE_TRUNC('month', date_commande)::DATE AS mois,
        SUM(ca_net)                              AS ca_net
    FROM clean.fact_ventes
    GROUP BY 1
)
SELECT
    mois,
    ROUND(ca_net) AS ca_net,
    ROUND(SUM(ca_net) OVER (PARTITION BY EXTRACT(YEAR FROM mois) ORDER BY mois)) AS cumul_annuel,
    -- les 2 premiers mois de 2025 sont des moyennes sur 1 et 2 mois seulement
    ROUND(AVG(ca_net) OVER (ORDER BY mois ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)) AS moyenne_mobile_3m
FROM mensuel
ORDER BY mois;


-- Q6. Les 3 produits qui rapportent le plus de marge dans chaque catégorie en 2026.
-- 💡 RANK() OVER (PARTITION BY categorie ORDER BY SUM(marge_brute) DESC)
WITH classement AS (
    SELECT
        p.categorie,
        p.nom_produit,
        SUM(f.marge_brute) AS marge_brute,
        RANK() OVER (PARTITION BY p.categorie ORDER BY SUM(f.marge_brute) DESC) AS rang
    FROM clean.fact_ventes f
    JOIN clean.dim_produit p ON p.produit_id = f.produit_id
    WHERE f.date_commande >= '2026-01-01' AND f.date_commande < '2027-01-01'
    GROUP BY p.categorie, p.produit_id, p.nom_produit
)
SELECT categorie, rang, nom_produit, ROUND(marge_brute) AS marge_brute
FROM classement
WHERE rang <= 3
ORDER BY categorie, rang;


-- Q7. Loi de Pareto : combien de clients font 80 % du CA 2026 ?
-- 💡 part cumulée = SUM(ca) OVER (ORDER BY ca DESC) / SUM(ca) OVER ()
WITH ca_client AS (
    SELECT client_id, SUM(ca_net) AS ca
    FROM clean.fact_ventes
    WHERE date_commande >= '2026-01-01' AND date_commande < '2027-01-01'
    GROUP BY client_id
),
cumul AS (
    SELECT
        client_id,
        ca,
        SUM(ca) OVER (ORDER BY ca DESC, client_id) / SUM(ca) OVER () AS part_cumulee
    FROM ca_client
)
SELECT
    -- le client qui fait franchir le seuil des 80 % est compté
    COUNT(*) FILTER (WHERE part_cumulee - ca / total < 0.80)                    AS nb_clients_80pct,
    COUNT(*)                                                                    AS nb_clients_actifs_2026,
    ROUND(100.0 * COUNT(*) FILTER (WHERE part_cumulee - ca / total < 0.80)
          / COUNT(*), 1)                                                        AS part_des_clients_pct
FROM cumul
CROSS JOIN (SELECT SUM(ca) AS total FROM ca_client) t;


-- Q8. Clients à risque : actifs en 2025, mais aucune commande depuis le 1er juillet 2026.
-- 💡 HAVING MAX(date_commande) < '2026-07-01'
-- (« commande » = commande livrée, seule présente dans fact_ventes)
SELECT
    cl.client_id,
    cl.nom_client,
    cl.pays,
    cl.type_client,
    MAX(f.date_commande)                                                 AS derniere_commande,
    ROUND(SUM(f.ca_net) FILTER (WHERE f.date_commande < '2026-01-01'))   AS ca_net_2025
FROM clean.fact_ventes f
JOIN clean.dim_client cl ON cl.client_id = f.client_id
GROUP BY cl.client_id, cl.nom_client, cl.pays, cl.type_client
HAVING COUNT(*) FILTER (WHERE f.date_commande < '2026-01-01') > 0
   AND MAX(f.date_commande) < '2026-07-01'
ORDER BY ca_net_2025 DESC;   -- les plus gros clients à reconquérir en premier


-- Q9. Réalisé vs objectif 2026 par pays (les objectifs viennent de votre fichier Excel).
--     Quels pays ont atteint leur objectif ?
-- Les deux côtés sont agrégés AVANT la jointure, pour ne pas multiplier les montants.
WITH realise AS (
    SELECT cl.pays, SUM(f.ca_net) AS ca_net
    FROM clean.fact_ventes f
    JOIN clean.dim_client cl ON cl.client_id = f.client_id
    WHERE f.date_commande >= '2026-01-01' AND f.date_commande < '2027-01-01'
    GROUP BY cl.pays
),
objectif AS (
    SELECT pays, SUM(objectif_ca) AS objectif_ca
    FROM clean.objectifs
    WHERE mois >= '2026-01-01' AND mois < '2027-01-01'
    GROUP BY pays
)
SELECT
    pays,
    ROUND(r.ca_net)                                AS ca_net_2026,
    ROUND(o.objectif_ca)                           AS objectif_2026,
    ROUND(r.ca_net - o.objectif_ca)                AS ecart,
    ROUND(100 * r.ca_net / o.objectif_ca, 1)       AS atteinte_pct,
    CASE
        WHEN r.ca_net IS NULL OR o.objectif_ca IS NULL THEN 'à vérifier'
        WHEN r.ca_net >= o.objectif_ca THEN 'Oui'
        ELSE 'Non'
    END                                            AS objectif_atteint
FROM realise r
FULL JOIN objectif o USING (pays)   -- un nom de pays mal orthographié reste visible
ORDER BY atteinte_pct DESC;


-- ✍️ CONCLUSION SQL : en 3 lignes, que répondez-vous déjà à la Directrice ?
-- 1. Le CA net progresse de 23,7 % (1,75 M$ -> 2,17 M$) mais la marge de 16 % seulement : le taux de marge passe de 20,8 % à 19,6 %.
-- 2. Deux causes : des remises élevées en Commercial terrain au Cameroun et au Sénégal (jusqu'à 14 % au S2 2026),
--    et la marge de l'Alimentaire qui tombe d'environ 14 % à 5,5 % à partir du T3 2026.
-- 3. Priorités 2027 : plafonner les remises terrain dans ces 2 pays, puis revoir les coûts d'achat et les prix de l'Alimentaire.
