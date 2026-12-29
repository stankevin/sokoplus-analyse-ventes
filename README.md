# SokoPlus Distribution — Pourquoi la marge baisse quand les ventes montent ?

**Projet d'analyse de données de bout en bout : Excel · SQL (PostgreSQL) · Python · Power BI**

> Projet de fin de bootcamp DataLendo. Entreprise et données **fictives**.

![Vue d'ensemble du tableau de bord](images/powerbi_1_vue_ensemble.png)

## Le contexte
SokoPlus Distribution vend en gros et demi-gros dans 6 pays d'Afrique. En 2026, les ventes progressent fortement mais la rentabilité recule. La Directrice commerciale demande : **où perdons-nous de la marge, pourquoi, et que faire en 2027 ?**

## Les résultats en 30 secondes
| Constat | Chiffre |
|---|---|
| Croissance du CA net en 2026 | **+23,7 %** (1,75 M$ → 2,17 M$) |
| Taux de marge | **20,8 % → 19,6 %** (−1,27 point) |
| Cause n°1 : remises terrain au Cameroun et au Sénégal | environ **34 000 $** de marge perdue |
| Cause n°2 : coûts alimentaires non répercutés (2ᵉ semestre) | environ **27 000 $** de marge perdue |
| Pays ayant atteint leur objectif 2026 | **2 sur 6** (Sénégal, Togo) |
| Clients qui font 80 % du CA 2026 | **202** sur 847 |

**Recommandations 2027**
1. Plafonner la remise terrain autour de 5 % au Cameroun et au Sénégal.
2. Renégocier les achats alimentaires et ajuster les prix de vente.
3. Relancer les 261 clients à risque, en commençant par les plus gros comptes.
4. Suivre ces indicateurs chaque mois dans le tableau de bord.

→ [Synthèse complète pour la Direction](05_rapport/synthese_direction.md)

## La démarche
```mermaid
flowchart LR
    A[ERP<br/>CSV bruts] --> C[(PostgreSQL<br/>raw → clean → analytics)]
    B[Fichiers Excel] -->|Power Query| C
    C --> D[Python<br/>pandas · Plotly · RFM]
    D -->|segments| C
    C --> E[Power BI]
    E --> F[Recommandations]
```

| Étape | Outil | Travail réalisé |
|---|---|---|
| 1 | Excel / Power Query | Nettoyage du catalogue (48 produits) et mise en colonnes des objectifs (72 lignes) |
| 2 | SQL | Mesure des problèmes de qualité, nettoyage, modèle en étoile, contrôles et 9 analyses |
| 3 | Python | Chiffrage des deux causes et segmentation des clients (récence, fréquence, montant) |
| 4 | Power BI | Modèle, mesures DAX et tableau de bord de 3 pages |

### Qualité des données : ce que le nettoyage a corrigé
- 14 clients en double et 150 lignes de commande en double
- 24 écritures différentes pour 6 villes, 2 formats de date
- 9 commandes sans client connu
- 1 006 prix écrits avec une virgule, 1 422 remises vides
- 186 quantités nulles, négatives ou aberrantes

Résultat : **32 641 lignes de ventes** fiables, avec des totaux identiques en SQL, Python et Power BI.

## Aperçu

### Diagnostic de la marge
![Diagnostic de la marge](images/powerbi_2_diagnostic.png)

### Portefeuille clients
![Portefeuille clients](images/powerbi_3_clients.png)

### Les remises par pays et canal (Python)
![Carte des remises](images/02_heatmap_remises.png)

## Organisation du dépôt
| Dossier | Contenu |
|---|---|
| [00_brief](00_brief/) | La demande métier |
| [01_excel](01_excel/) | Fichiers Excel et consignes |
| [02_sql](02_sql/) | Scripts SQL numérotés |
| [03_python](03_python/) | Notebook d'analyse |
| [04_powerbi](04_powerbi/) | Projet Power BI (`SokoPlus_Dashboard.pbip`) |
| [05_rapport](05_rapport/) | Synthèse |

## Reproduire le projet
**Prérequis :** PostgreSQL 15+, Python 3.10+, Power BI Desktop.

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
Copy-Item .env.example .env      # puis y mettre votre mot de passe PostgreSQL

$env:PGCLIENTENCODING = "UTF8"
psql -U postgres -c "CREATE DATABASE sokoplus;"
psql -U postgres -d sokoplus -f 02_sql/01_creer_schemas.sql
psql -U postgres -d sokoplus -f 02_sql/02_charger_donnees.sql
psql -U postgres -d sokoplus -f 02_sql/04_nettoyer_et_modeliser.sql
psql -U postgres -d sokoplus -f 02_sql/07_vues_powerbi.sql
```

Exécuter ensuite le notebook [analyse_sokoplus_starter.ipynb](03_python/analyse_sokoplus_starter.ipynb), puis ouvrir `04_powerbi/SokoPlus_Dashboard.pbip` et cliquer sur **Actualiser**.

## Limites
Les pertes sont des ordres de grandeur, calculés à volumes inchangés. L'origine de la hausse des coûts alimentaires reste à établir.

## Compétences démontrées
- Contrôle et nettoyage de données (Power Query, SQL)
- Modélisation en étoile et requêtes analytiques (CTE, fonctions de fenêtre)
- Analyse et visualisation en Python (pandas, Plotly, segmentation RFM)
- Modélisation DAX et conception de tableau de bord
- Restitution orientée décision

Projet réalisé avec l'aide d'un assistant IA.

## Auteur
**SANOU B. Stanislas Kévin** — [GitHub](https://github.com/stankevin)
