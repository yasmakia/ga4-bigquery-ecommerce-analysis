-- 05 · Funnel ordonné : produit vu → panier → paiement → achat, DANS CET ORDRE
-- Corrige la limite du funnel 03 : chaque étape n'est comptée que si elle a lieu
-- APRÈS l'étape précédente pour le même utilisateur.
WITH steps AS (
  SELECT user_pseudo_id AS uid, event_name, event_timestamp AS ts
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
),
-- 1re vue produit de chaque utilisateur (fonction de fenêtre)
first_view AS (
  SELECT DISTINCT uid, MIN(ts) OVER (PARTITION BY uid) AS t1
  FROM steps WHERE event_name = 'view_item'
),
-- 1er ajout au panier APRÈS cette vue
cart AS (
  SELECT v.uid, MIN(s.ts) AS t2
  FROM first_view v JOIN steps s
    ON s.uid = v.uid AND s.event_name = 'add_to_cart' AND s.ts > v.t1
  GROUP BY v.uid
),
-- 1er début de paiement APRÈS cet ajout
checkout AS (
  SELECT c.uid, MIN(s.ts) AS t3
  FROM cart c JOIN steps s
    ON s.uid = c.uid AND s.event_name = 'begin_checkout' AND s.ts > c.t2
  GROUP BY c.uid
),
-- 1er achat APRÈS ce début de paiement
buy AS (
  SELECT k.uid, MIN(s.ts) AS t4
  FROM checkout k JOIN steps s
    ON s.uid = k.uid AND s.event_name = 'purchase' AND s.ts > k.t3
  GROUP BY k.uid
),
funnel AS (
  SELECT 1 AS step_order, 'view_item' AS step, COUNT(*) AS users FROM first_view
  UNION ALL SELECT 2, 'add_to_cart', COUNT(*) FROM cart
  UNION ALL SELECT 3, 'begin_checkout', COUNT(*) FROM checkout
  UNION ALL SELECT 4, 'purchase', COUNT(*) FROM buy
)
SELECT
  step_order,
  step,
  users,
  ROUND(100 * users / LAG(users) OVER (ORDER BY step_order), 1) AS pct_from_previous,
  ROUND(100 * users / FIRST_VALUE(users) OVER (ORDER BY step_order), 2) AS pct_from_view
FROM funnel
ORDER BY step_order;
