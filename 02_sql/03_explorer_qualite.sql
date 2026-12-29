-- =============================================================================
-- SokoPlus Distribution — Étape SQL 3 : profiler les données brutes   [À COMPLÉTER]
-- Règle d'or : on ne nettoie JAMAIS sans avoir d'abord mesuré les problèmes.
-- Pour chaque TODO, écrivez la requête puis notez le résultat en commentaire.
-- =============================================================================

-- EXEMPLE (fourni) : combien de lignes dans chaque table brute ?
SELECT 'clients' AS table_source, COUNT(*) AS nb FROM raw.clients
UNION ALL SELECT 'commandes', COUNT(*) FROM raw.commandes
UNION ALL SELECT 'lignes_commande', COUNT(*) FROM raw.lignes_commande;

-- TODO 1 : Quels client_id apparaissent plusieurs fois dans raw.clients ?
-- 💡 GROUP BY + HAVING COUNT(*) > 1
-- Résultat : 14 clients en double

SELECT * FROM raw.clients;

SELECT  client_id
FROM raw.clients
GROUP BY client_id
HAVING COUNT(*) > 1;

-- TODO 2 : De combien de façons différentes les villes sont-elles écrites ?
-- 💡 GROUP BY ville ORDER BY ville — regardez les majuscules et les espaces
-- Résultat : 24 écritures différentes pour 6 villes réelles

SELECT
    COUNT(DISTINCT ville)              AS nb_ecritures,
    COUNT(DISTINCT LOWER(TRIM(ville))) AS nb_apres_nettoyage
FROM raw.clients;

-- TODO 3 : Combien de clients ont un type_client vide ? Un email vide ?
-- 💡 COUNT(*) FILTER (WHERE COALESCE(TRIM(type_client), '') = '')

SELECT
    COUNT(*) FILTER (WHERE COALESCE(TRIM(type_client), '') = '') AS nb_type_vide,
    COUNT(*) FILTER (WHERE COALESCE(TRIM(email), '') = '')       AS nb_email_vide,
    COUNT(*)                                                     AS nb_lignes
FROM raw.clients;

-- TODO 4 : Les dates de commande sont-elles toutes au même format ?
-- 💡 Expressions régulières : date_commande ~ '^\d{4}-\d{2}-\d{2}$' (AAAA-MM-JJ)
--                             date_commande ~ '^\d{2}/\d{2}/\d{4}$' (JJ/MM/AAAA)

SELECT
    CASE
        WHEN date_commande ~ '^\d{4}-\d{2}-\d{2}$' THEN 'AAAA-MM-JJ'
        WHEN date_commande ~ '^\d{2}/\d{2}/\d{4}$' THEN 'JJ/MM/AAAA'
        WHEN COALESCE(TRIM(date_commande), '') = '' THEN 'vide'
        ELSE 'autre'
    END                AS format_date,
    COUNT(*)           AS nb_commandes,
    MIN(date_commande) AS exemple_1,
    MAX(date_commande) AS exemple_2
FROM raw.commandes
GROUP BY format_date
ORDER BY nb_commandes DESC;

-- TODO 5 : Quelles valeurs prennent les colonnes statut et canal ?
-- 💡 Deux GROUP BY réunis par UNION ALL

SELECT
    'statut'             AS colonne,
    '[' || statut || ']' AS valeur,
    COUNT(*)             AS nb_commandes
FROM raw.commandes
GROUP BY statut

UNION ALL

SELECT
    'canal',
    '[' || canal || ']',
    COUNT(*)
FROM raw.commandes
GROUP BY canal

ORDER BY colonne DESC, valeur;

-- TODO 6 : Y a-t-il des commandes dont le client n'existe pas (commandes « orphelines ») ?
-- 💡 LEFT JOIN raw.clients ... WHERE cl.client_id IS NULL

-- TODO 6 : commandes dont le client n'existe pas dans raw.clients
SELECT
    c.commande_id,
    c.date_commande,
    c.client_id,
    c.canal,
    c.statut
FROM raw.commandes AS c
LEFT JOIN raw.clients AS cl
    ON cl.client_id = c.client_id
WHERE cl.client_id IS NULL
ORDER BY c.client_id, c.commande_id;

-- Résultat : 9 commandes orphelines

SELECT
    COUNT(*)                    AS nb_commandes_orphelines,
    COUNT(DISTINCT c.client_id) AS nb_clients_inconnus
FROM raw.commandes AS c
LEFT JOIN raw.clients AS cl
    ON cl.client_id = c.client_id
WHERE cl.client_id IS NULL;

-- TODO 7 : Combien de lignes de commande sont en double (même ligne_id) ?
-- 💡 COUNT(*) - COUNT(DISTINCT ligne_id)

SELECT
    COUNT(*)                            AS nb_lignes,
    COUNT(DISTINCT ligne_id)            AS nb_ligne_id_uniques,
    COUNT(*) - COUNT(DISTINCT ligne_id) AS nb_lignes_en_trop
FROM raw.lignes_commande;

-- TODO 8 : Combien de quantités nulles ou négatives ? aberrantes (>= 1000) ?
--          Combien de prix écrits avec une virgule ? de remises vides ?
-- 💡 quantite::INT, prix_unitaire LIKE '%,%'

SELECT
    COUNT(*) FILTER (WHERE NULLIF(TRIM(quantite), '')::NUMERIC <= 0)    AS nb_qte_nulle_ou_negative,
    COUNT(*) FILTER (WHERE NULLIF(TRIM(quantite), '')::NUMERIC >= 1000) AS nb_qte_aberrante,
    COUNT(*) FILTER (WHERE COALESCE(TRIM(quantite), '') = '')           AS nb_qte_vide,
    COUNT(*) FILTER (WHERE prix_unitaire LIKE '%,%')                    AS nb_prix_avec_virgule,
    COUNT(*) FILTER (WHERE COALESCE(TRIM(remise_pct), '') = '')         AS nb_remise_vide
FROM raw.lignes_commande;


-- ✍️ SYNTHÈSE : listez ici les règles de nettoyage que vous allez appliquer à l'étape 4.

-- Clients
--  1. 14 client_id en double (copies identiques) : garder une seule ligne par client_id.
--  2. 24 écritures pour 6 villes : harmoniser en Kinshasa, Brazzaville, Dakar,
--     Yaoundé, Lomé, Libreville (casse, espaces, accents, "Kin", "Brazza").
--  3. 21 type_client vides : remplacer par 'Non renseigné'.
--  4. 162 emails vides : remplacer par NULL.
--  5. Nettoyer les espaces (TRIM) et convertir date_inscription en DATE.
--
-- Commandes
--  6. Dates : 13385 en AAAA-MM-JJ et 841 en JJ/MM/AAAA : convertir en DATE.
--  7. Canal : 'Terrain' -> 'Commercial terrain' ; 'whatsapp' -> 'WhatsApp' ;
--     'site web' -> 'Site web'.
--  8. Statut : 'LIVRÉE', 'Livree', 'livree' -> 'Livrée' ; 'annulee' -> 'Annulée' ;
--     'retournee' -> 'Retournée'.
--  9. 9 commandes orphelines (client inexistant) : les exclure.
--
-- Lignes de commande
-- 10. 150 lignes en trop (copies identiques) : garder une seule ligne par ligne_id.
-- 11. 1006 prix avec une virgule : remplacer par un point, convertir en NUMERIC(10,2).
-- 12. 1422 remises vides : remplacer par 0.
-- 13. 180 quantités <= 0 et 6 quantités >= 1000 : les exclure (garder 1 à 999).    
--
-- Périmètre de fact_ventes
-- 14. Ne garder que les commandes au statut 'Livrée'.