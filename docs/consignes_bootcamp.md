# 🎯 Projet final — SokoPlus Distribution
### Bootcamp *Excel, SQL, Power BI et Python boostés par l'IA* · DataLendo

> **Votre mission :** vous êtes data analyst chez SokoPlus Distribution. Les ventes 2026 ont fortement progressé, mais la rentabilité baisse. La Directrice commerciale vous demande **où l'entreprise perd de la marge, pourquoi, et que faire en 2027.**
> Vous allez répondre comme en entreprise : de la donnée brute jusqu'à la recommandation, avec les 4 outils du bootcamp, puis publier votre travail sur GitHub.

Entreprise et données **fictives**, créées pour la formation.

---

## 1. Commencez par lire le brief
➡️ [`00_brief/brief_projet.md`](00_brief/brief_projet.md) : l'entreprise, le message de la Directrice, les 5 questions d'analyse, les données reçues et les définitions (CA, marge, taux de marge).

**Ne touchez à aucun outil avant d'avoir lu le brief.** Un analyste commence par la question, jamais par l'outil.

## 2. Ce que contient ce kit

| Dossier | Ce que vous y trouvez | Ce que vous devez faire |
|---|---|---|
| `00_brief/` | La demande métier | Lire, reformuler les questions dans vos mots |
| `01_excel/` | 2 fichiers Excel « sales » + consignes | Les nettoyer avec **Power Query** |
| `02_sql/` | Scripts 01, 02 et 08 **fournis**, scripts 03 à 07 **à compléter** | Construire une base fiable et répondre aux questions |
| `03_python/` | Notebook **à trous** | Visualiser, chiffrer les causes, segmenter les clients |
| `04_powerbi/` | Consignes + thème | Construire le tableau de bord (3 pages) |
| `05_rapport/` | Modèle de synthèse | Rédiger vos conclusions et recommandations 2027 |
| `data/raw/` | Les 3 exports bruts de l'ERP | Ne jamais les modifier à la main |
| `data/processed/` | Vide | Vos fichiers nettoyés iront ici |
| `docs/` | Prompts IA, guide GitHub, modèle de README | À utiliser tout au long du projet |

Dans les fichiers à compléter, cherchez les marqueurs **`TODO`** : chacun est une tâche, avec un indice 💡.

## 3. Le parcours, étape par étape

| # | Étape | Outil | Consignes | Durée indicative |
|---|---|---|---|---|
| 0 | Cadrer la demande | — | `00_brief/` | 15 min |
| 1 | Préparer les fichiers métiers | Excel / Power Query | [`01_excel/CONSIGNES_EXCEL.md`](01_excel/CONSIGNES_EXCEL.md) | 45 min |
| 2 | Charger, nettoyer, modéliser, analyser | PostgreSQL | `02_sql/` (scripts dans l'ordre) | 2 h |
| 3 | Visualiser, chiffrer, segmenter | Python | `03_python/analyse_sokoplus_starter.ipynb` | 1 h 30 |
| 4 | Le tableau de bord | Power BI | [`04_powerbi/CONSIGNES_POWERBI.md`](04_powerbi/CONSIGNES_POWERBI.md) | 1 h 30 |
| 5 | Restituer | — | [`05_rapport/modele_synthese.md`](05_rapport/modele_synthese.md) | 30 min |
| 6 | Publier | Git / GitHub | [`docs/publier_sur_github.md`](docs/publier_sur_github.md) | 20 min |

## 4. Installation
**Prérequis :** PostgreSQL 15+, Python 3.10+, VS Code (extensions *Python*, *Jupyter*, *SQLTools*), Excel 2016+ ou Microsoft 365, Power BI Desktop, Git.

```bash
# Depuis le dossier du projet, dans le terminal de VS Code
python -m venv .venv
.venv\Scripts\activate            # macOS / Linux : source .venv/bin/activate
pip install -r requirements.txt

# Créer la base de données
psql -U postgres -c "CREATE DATABASE sokoplus;"
```
Copiez `.env.example` en `.env` et mettez-y votre mot de passe PostgreSQL. Le fichier `.env` ne sera **jamais** publié (il est dans `.gitignore`).

Toutes les commandes `psql` se lancent **depuis la racine du projet**, par exemple :
```bash
psql -U postgres -d sokoplus -f 02_sql/01_creer_schemas.sql
```

## 5. Vos chiffres de contrôle ✅
Si vous retrouvez ces valeurs, votre nettoyage est juste. Elles doivent être **identiques** dans SQL, Excel, Python et Power BI.

| Contrôle | Valeur attendue |
|---|---|
| Produits après nettoyage Excel | 48 |
| Lignes d'objectifs après dépivotage | 72 |
| Clients uniques | 900 |
| Lignes de ventes retenues (`clean.fact_ventes`) | 32 641 |
| CA net 2025 | 1 750 572 $ |
| CA net 2026 | 2 166 163 $ |

Les autres résultats (causes, montants, segments), c'est à vous de les trouver. 😉

## 6. L'IA : votre copilote, pas votre pilote
À chaque étape, [`docs/prompts_ia.md`](docs/prompts_ia.md) propose des prompts. Trois règles :
1. Donnez le **contexte** (outil, noms exacts des colonnes).
2. Demandez une **explication**, pas seulement du code.
3. **Vérifiez** toujours avec un chiffre de contrôle. Vous signez le résultat, pas l'IA.

## 7. Grille d'auto-évaluation
Cochez avant de publier :

- [ ] J'ai reformulé la demande en questions mesurables.
- [ ] Mes fichiers Excel sont nettoyés avec Power Query (pas à la main) et exportés en CSV.
- [ ] Mes scripts SQL tournent du premier au dernier sans erreur.
- [ ] J'ai mesuré les problèmes de qualité **avant** de les corriger, et je sais dire ce que le nettoyage a retiré.
- [ ] Je retrouve les chiffres de contrôle dans les 4 outils.
- [ ] J'ai identifié **les deux causes** de la baisse de marge et je les ai **chiffrées en dollars**.
- [ ] J'ai segmenté les clients et je sais lesquels protéger.
- [ ] Mon tableau de bord répond à une question par page.
- [ ] Ma synthèse tient en une page : constat, causes chiffrées, recommandations 2027, limites.
- [ ] Mon dépôt GitHub a un README de portfolio, des commits par étape et aucun mot de passe.

## 8. Livrable final
Un **dépôt GitHub public** avec votre README de portfolio (modèle : [`docs/modele_README_portfolio.md`](docs/modele_README_portfolio.md)) : remplacez ce fichier par votre README une fois le projet terminé.
Partagez le lien sur LinkedIn en 3 lignes : la question, ce que vous avez découvert, les outils utilisés.

Bon projet ! 🚀
