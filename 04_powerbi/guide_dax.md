# Guide pas à pas — Power BI

À faire avant : scripts SQL 04 puis 07, puis le notebook Python (il remplit `segments_clients`).

## 1. Se connecter

`Obtenir des données` → `Base de données PostgreSQL` → serveur `localhost`, base `sokoplus`, mode **Importer**.

Cocher uniquement le schéma `analytics`, puis renommer :

| Vue / table | Nom dans Power BI |
|---|---|
| v_ventes | Ventes |
| v_clients | Clients |
| v_produits | Produits |
| v_objectifs | Objectifs |
| segments_clients | Segments |

Dans Power Query, vérifier les types : `date_commande`, `mois`, `date_inscription` en **Date** ; les montants en **Nombre décimal**.

## 2. Tables calculées

`Modélisation` → `Nouvelle table` :

```dax
Calendrier =
ADDCOLUMNS (
    CALENDAR ( DATE ( 2025, 1, 1 ), DATE ( 2026, 12, 31 ) ),
    "Année", YEAR ( [Date] ),
    "Mois Num", MONTH ( [Date] ),
    "Mois", FORMAT ( [Date], "mmm" ),
    "Année-Mois", FORMAT ( [Date], "yyyy-mm" ),
    "Trimestre", YEAR ( [Date] ) & "-T" & ROUNDUP ( MONTH ( [Date] ) / 3, 0 )
)
```

```dax
Pays = DISTINCT ( Clients[pays] )
```

- `Calendrier` → `Marquer en tant que table de dates` → colonne `Date`.
- Colonne `Mois` → `Trier par colonne` → `Mois Num`.

## 3. Relations (vue Modèle)

| De (côté 1) | Vers | Type |
|---|---|---|
| Calendrier[Date] | Ventes[date_commande] | 1 à plusieurs |
| Calendrier[Date] | Objectifs[mois] | 1 à plusieurs |
| Clients[client_id] | Ventes[client_id] | 1 à plusieurs |
| Produits[produit_id] | Ventes[produit_id] | 1 à plusieurs |
| Pays[pays] | Clients[pays] | 1 à plusieurs |
| Pays[pays] | Objectifs[pays] | 1 à plusieurs |
| Clients[client_id] | Segments[client_id] | 1 à 1 |

Supprimer les relations créées automatiquement qui ne sont pas dans ce tableau.

## 4. Mesures

Créer la table : `Entrer des données` → nom `_Mesures` → `Charger`. Puis `Nouvelle mesure`, **une à la fois**.

```dax
CA Net = SUM ( Ventes[ca_net] )
```
```dax
CA Brut = SUM ( Ventes[ca_brut] )
```
```dax
Remises = SUM ( Ventes[montant_remise] )
```
```dax
Marge Brute = SUM ( Ventes[marge_brute] )
```
```dax
Nb Commandes = DISTINCTCOUNT ( Ventes[commande_id] )
```
```dax
Clients Actifs = DISTINCTCOUNT ( Ventes[client_id] )
```
```dax
Taux de Marge = DIVIDE ( [Marge Brute], [CA Net] )
```
```dax
Taux de Remise = DIVIDE ( [Remises], [CA Brut] )
```
```dax
Panier Moyen = DIVIDE ( [CA Net], [Nb Commandes] )
```
```dax
CA N-1 = CALCULATE ( [CA Net], SAMEPERIODLASTYEAR ( Calendrier[Date] ) )
```
```dax
Taux de Marge N-1 = CALCULATE ( [Taux de Marge], SAMEPERIODLASTYEAR ( Calendrier[Date] ) )
```
```dax
Évol CA % = DIVIDE ( [CA Net] - [CA N-1], [CA N-1] )
```
```dax
Écart Taux de Marge (pts) =
IF (
    NOT ISBLANK ( [Taux de Marge N-1] ),
    ( [Taux de Marge] - [Taux de Marge N-1] ) * 100
)
```
```dax
Objectif CA = SUM ( Objectifs[objectif_ca] )
```
```dax
Atteinte Objectif % =
DIVIDE (
    CALCULATE ( [CA Net], KEEPFILTERS ( Calendrier[Année] = 2026 ) ),
    [Objectif CA]
)
```
```dax
Clients à Risque =
CALCULATE ( COUNTROWS ( Segments ), Segments[segment] = "À risque" )
```

Formats : les taux, `Évol CA %` et `Atteinte Objectif %` en **Pourcentage** ; les montants sans décimales.

## 5. Contrôle avant les visuels

Poser des cartes, filtrer `Calendrier[Année]` = 2026 :

| Mesure | Attendu |
|---|---|
| CA Net | 2 166 163 |
| Marge Brute | 423 594 |
| Taux de Marge | 19,56 % |
| Évol CA % | 23,7 % |
| Écart Taux de Marge (pts) | -1,27 |
| Taux de Remise | 5,10 % |
| Nb Commandes | 7 082 |
| Clients Actifs | 847 |
| Atteinte Objectif % | 99,3 % |

Si le CA Net est différent, corriger avant de continuer.

## 6. Les 3 pages

Appliquer d'abord le thème : `Affichage` → `Thèmes` → `Parcourir` → `theme_sokoplus.json`.

### Page 1 — Vue d'ensemble : est-ce qu'on va bien ?

| Visuel | Champs |
|---|---|
| 3 segments | Calendrier[Année], Pays[pays], Ventes[canal] |
| 4 cartes | CA Net, Évol CA %, Taux de Marge, Écart Taux de Marge (pts) |
| Histogramme groupé et courbe | X : Calendrier[Année-Mois] ; colonnes : CA Net ; courbe : Taux de Marge |
| Histogramme à barres | Y : Pays[pays] ; X : Atteinte Objectif % |

Titre proposé : « CA +23,7 % en 2026, mais taux de marge en baisse ».

Les objectifs n'existent pas par canal : quand un canal est sélectionné, `Atteinte Objectif %` compare les ventes d'un seul canal à l'objectif total. Désactiver l'interaction du segment `canal` sur ce visuel (`Format` → `Modifier les interactions`).

### Page 2 — Diagnostic : où perd-on de l'argent ?

| Visuel | Champs |
|---|---|
| Matrice avec mise en forme conditionnelle | lignes : Pays[pays] ; colonnes : Ventes[canal] ; valeurs : Taux de Remise |
| Courbes | X : Calendrier[Trimestre] ; valeurs : Taux de Marge ; légende : Produits[categorie] |
| Histogramme groupé | X : Pays[pays] ; valeurs : Taux de Marge, Taux de Marge N-1 |

Filtrer la page sur l'année 2026 pour la matrice et la comparaison N-1. Exclure le graphique par trimestre de ce filtre pour garder les 8 trimestres.

Titres proposés : « Cameroun et Sénégal : remises terrain très au-dessus des autres » ; « La marge de l'Alimentaire chute au 3e trimestre 2026 ».

### Page 3 — Clients : qui faut-il protéger ?

| Visuel | Champs |
|---|---|
| Treemap | catégorie : Segments[segment] ; valeurs : somme de Segments[montant] |
| Carte | Clients à Risque |
| Tableau | Clients[nom_client], Clients[pays], Clients[ville], Segments[recence_j], Segments[frequence], Segments[montant] |

Sur le tableau : filtre `Segments[segment]` = « À risque », tri par `montant` décroissant.

Titre proposé : « 165 Champions font 58,5 % du CA ; 261 clients à risque à relancer ».

Les segments portent sur 2025-2026 en entier : ne pas mettre de segment « Année » sur cette page.

## 7. Terminer

Enregistrer `SokoPlus_Dashboard.pbix` dans `04_powerbi/` et exporter une capture de chaque page dans `images/`.
