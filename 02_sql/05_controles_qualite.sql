-- =============================================================================
-- SokoPlus Distribution — Étape SQL 5 : contrôler le nettoyage   [À COMPLÉTER]
-- Un analyste senior prouve que ses chiffres sont justes AVANT de les présenter.
-- =============================================================================

-- TODO 1 : Un tableau « ce que le nettoyage a retiré » :
--   clients bruts / clients uniques / commandes brutes / commandes rattachées /
--   commandes livrées / lignes brutes / lignes retenues
-- 💡 une suite de SELECT 'libellé', COUNT(*) FROM ... réunis par UNION ALL
-- ✅ attendu : 900 clients uniques, 32 641 lignes retenues
SELECT 'clients bruts' AS controle, COUNT(*) AS nb FROM raw.clients
UNION ALL SELECT 'clients uniques',      COUNT(*) FROM clean.dim_client
UNION ALL SELECT 'commandes brutes',     COUNT(*) FROM raw.commandes
UNION ALL SELECT 'commandes rattachées', COUNT(*) FROM clean.commandes
UNION ALL SELECT 'commandes livrées',    COUNT(*) FROM clean.commandes WHERE statut = 'Livrée'
UNION ALL SELECT 'lignes brutes',        COUNT(*) FROM raw.lignes_commande
UNION ALL SELECT 'lignes retenues',      COUNT(*) FROM clean.fact_ventes;


-- TODO 2 : Vérifier qu'il ne reste que 6 villes et 3 canaux propres
SELECT 'ville' AS colonne, ville AS valeur, COUNT(*) AS nb
FROM clean.dim_client
GROUP BY ville
UNION ALL
SELECT 'canal', canal, COUNT(*)
FROM clean.commandes
GROUP BY canal
ORDER BY colonne, valeur;


-- TODO 3 : Vérifier qu'aucune date n'est vide et que la période va du 01/01/2025 au 31/12/2026
SELECT
    COUNT(*) FILTER (WHERE date_commande IS NULL) AS nb_dates_vides,   -- attendu : 0
    MIN(date_commande)                            AS premiere_date,
    MAX(date_commande)                            AS derniere_date
FROM clean.commandes;


-- TODO 4 : Vérifier que CA brut − remises = CA net (à l'arrondi près)
SELECT
    SUM(ca_brut)                                  AS ca_brut,
    SUM(montant_remise)                           AS remises,
    SUM(ca_net)                                   AS ca_net,
    SUM(ca_brut) - SUM(montant_remise) - SUM(ca_net) AS ecart,         -- attendu : 0
    COUNT(*) FILTER (WHERE ABS(ca_brut - montant_remise - ca_net) > 0.01) AS nb_lignes_en_ecart
FROM clean.fact_ventes;


-- TODO 5 : Les chiffres de référence par année : CA net, marge brute, nombre de commandes
-- ✅ attendu : CA net 2025 = 1 750 572 · CA net 2026 = 2 166 163
SELECT
    EXTRACT(YEAR FROM date_commande)::INT AS annee,
    ROUND(SUM(ca_net))                    AS ca_net,
    ROUND(SUM(marge_brute))               AS marge_brute,
    COUNT(DISTINCT commande_id)           AS nb_commandes
FROM clean.fact_ventes
GROUP BY annee
ORDER BY annee;
