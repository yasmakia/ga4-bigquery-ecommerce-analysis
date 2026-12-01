# 🛒 ga4-bigquery-ecommerce-analysis

> Analyse SQL des données **GA4 de la Google Merchandise Store** (boutique officielle de Google : t-shirts, mugs, goodies) dans **BigQuery**, du 1er novembre 2020 au 31 janvier 2021, avec des constats chiffrés et des recommandations business.

![BigQuery](https://img.shields.io/badge/BigQuery-SQL-669DF6?logo=googlebigquery&logoColor=white)
![GA4](https://img.shields.io/badge/GA4-export%20BigQuery-E37400?logo=googleanalytics&logoColor=white)
![Python](https://img.shields.io/badge/Python-matplotlib-3776AB?logo=python&logoColor=white)

![Dashboard](images/dashboard.svg)

## 1. Contexte

Google publie gratuitement l'export BigQuery brut (anonymisé) de la propriété GA4 de sa boutique en ligne : `bigquery-public-data.ga4_obfuscated_sample_ecommerce`. Cela représente 92 jours, **270 154 utilisateurs**, **360 129 sessions** et **4 452 commandes**, sur une période qui couvre le Black Friday et Noël.

Je me mets dans la peau de la Data Analyst de la boutique, qui doit répondre aux questions de sa manager.

## 2. Les questions

1. **Trafic** : combien de visiteurs et de sessions, et comment ça évolue ? Quel effet ont eu le Black Friday et Noël ?
2. **Funnel** : à quelle étape du parcours d'achat perd-on les clients (produit vu → panier → paiement → achat) ?
3. **Revenus** : quelles sources et quels appareils rapportent le plus ?

## 3. Méthode

| Étape | Outil |
|---|---|
| Requêtes sur l'export GA4 brut (tables `events_*` filtrées avec `_TABLE_SUFFIX`) | **BigQuery / SQL** |
| Lecture des paramètres d'événement imbriqués (`ga_session_id`) | `UNNEST(event_params)` |
| Funnel par utilisateur et par appareil, ligne de total | agrégations conditionnelles `MAX(IF(...))` + `ROLLUP` |
| Ventilation par support et par appareil dans une seule requête | `UNION ALL` + `COUNT(DISTINCT ...)` |
| Visualisation | Python / matplotlib (export des résultats dans [`results/`](results)) |

| Requête | Question |
|---|---|
| [`01_events_overview.sql`](sql/01_events_overview.sql) | Quels événements sont collectés, et en quel volume ? |
| [`02_users_sessions_daily.sql`](sql/02_users_sessions_daily.sql) | Utilisateurs et sessions jour par jour |
| [`03_purchase_funnel.sql`](sql/03_purchase_funnel.sql) | Funnel d'achat global et par appareil |
| [`04_revenue_by_source.sql`](sql/04_revenue_by_source.sql) | CA, transactions et taux de conversion par support et par appareil |

Les résultats bruts de chaque requête sont dans [`results/`](results) au format CSV.

## 4. Constats

### ① Le pic de trafic n'est pas le Black Friday, mais la 2ᵉ semaine de décembre
- Le **Black Friday (27 nov.)** génère **3 985 sessions**, soit seulement +14 % par rapport à la moyenne du 1er au 19 novembre (3 485 sessions/jour).
- Le vrai pic tombe le **8 décembre, avec 7 588 sessions** (×2,2 par rapport à début novembre), et le trafic reste au-dessus de 5 600 sessions/jour du 8 au 11 décembre. Ce sont probablement les dernières dates de commande pour une livraison avant Noël.
- Sur la période du 23 nov. au 13 déc., la moyenne est de 4 660 sessions/jour (**+34 %** par rapport à début novembre). Le trafic s'effondre ensuite à Noël : environ 2 650–2 800 sessions/jour du 24 au 27 décembre.
- Les week-ends sont systématiquement les jours les plus creux (minimum : 2 170 sessions le dimanche 8 nov.).

### ② La grosse fuite du funnel est l'ajout au panier, et le mobile convertit aussi bien que le desktop

![Funnel](images/funnel.svg)

| Étape | Utilisateurs | Passage à l'étape suivante |
|---|---|---|
| Produit vu | 62 576 | **20,5 %** ajoutent au panier |
| Ajout au panier | 12 802 | 77,0 % commencent le paiement |
| Début du paiement | 9 852 | **45,6 %** achètent |
| Achat | 4 489 | 7,2 % des utilisateurs qui ont vu un produit |

- **79,5 %** des utilisateurs qui voient un produit ne l'ajoutent jamais au panier : c'est la plus grosse perte en volume (près de 50 000 personnes).
- Plus de la moitié (**54,4 %**) des utilisateurs qui commencent le paiement n'achètent pas. Le détail des événements montre une chute nette entre la saisie de la livraison (`add_shipping_info` : 9 714 utilisateurs) et celle du paiement (`add_payment_info` : 5 751), soit **−41 %**. C'est typiquement le moment où les frais de port apparaissent.
- L'idée reçue « on perd les clients sur mobile » **ne se vérifie pas** : le mobile convertit autant que le desktop, voire un peu mieux (7,46 % contre 7,0 % de la vue produit à l'achat, et 1,27 % contre 1,23 % de conversion par session).

### ③ L'organique apporte le plus de CA, le référent convertit le mieux, et le payant sous-performe
**Chiffre d'affaires total : 362 165 $**, panier moyen de 81,35 $.

| Support | Part des sessions | Part du CA | Taux de conversion |
|---|---|---|---|
| Organic (SEO) | 34,1 % | 28,7 % (104 k$) | 1,01 % |
| Referral | 17,6 % | **23,1 %** (84 k$) | **1,56 %** |
| Direct | 23,2 % | 22,0 % (80 k$) | 1,16 % |
| CPC (Google Ads) | 4,3 % | **2,5 %** (9 k$) | **0,85 %** (le plus bas) |

- Le **référent** rapporte 1,31 $ par session, contre 0,85 $ pour l'organique et 0,58 $ pour le CPC.
- **Desktop : 58 % du CA, mobile : 41 %, tablette : 2 %**, des parts quasi identiques à leurs parts de sessions. Les deux appareils sont donc aussi rentables l'un que l'autre.

## 5. Recommandations

1. **Travailler la fiche produit en priorité, avant le tunnel de paiement.** C'est là que 4 visiteurs sur 5 décrochent. À tester : photos et guide des tailles plus visibles, bouton « Ajouter au panier » fixe sur mobile, mise en avant des avis et du stock.
2. **Afficher les frais de livraison dès la fiche produit ou le panier.** La chute de 41 % entre la livraison et le paiement indique une mauvaise surprise au moment du coût final. Tester aussi un seuil de livraison gratuite proche du panier moyen (environ 80 $).
3. **Recaler le calendrier commercial et le budget d'acquisition.** Lancer les campagnes de fin d'année début décembre plutôt que miser sur le Black Friday, réduire ou retravailler les campagnes Google Ads (conversion de 0,85 %), et réinvestir dans les partenariats et liens référents, qui convertissent le mieux.

## 6. Limites

- Le dataset est **anonymisé** par Google : une partie des sources est masquée (`(data deleted)` = 14 % du CA, `<Other>`). Les conclusions par source sont donc des tendances, pas des chiffres exacts.
- `traffic_source` correspond au **premier contact** de l'utilisateur, pas à la source de la session d'achat.
- Le funnel compte les utilisateurs ayant déclenché chaque événement sur la période, sans contrôler l'ordre chronologique des étapes.
- La somme des sessions quotidiennes (360 974) dépasse légèrement le total (360 129), car les sessions à cheval sur minuit sont comptées sur deux jours.

## 7. Dashboard

Le visuel en haut de page est généré en Python à partir des résultats des requêtes. Une version interactive est disponible sur **[Looker Studio](https://lookerstudio.google.com/reporting/8b97f14d-5f21-4703-9d83-fb0d06cc8416)** : elle est branchée en direct sur BigQuery, avec des filtres par période, appareil et medium.

## 8. Utilisation de l'IA

J'ai utilisé l'IA (Claude) pour m'aider à structurer les requêtes et à rédiger l'analyse, puis **j'ai exécuté chaque requête dans BigQuery et vérifié chaque chiffre** de ce README contre les résultats (fichiers dans [`results/`](results)).

## Reproduire l'analyse

1. Ouvrir la [console BigQuery](https://console.cloud.google.com/bigquery). Le bac à sable gratuit suffit, sans carte bancaire.
2. Copier-coller une requête du dossier [`sql/`](sql) et l'exécuter. Le dataset est public.

---

**Yasmine Makia** — Digital Product Owner & développeuse full stack · web, data, marketing.
