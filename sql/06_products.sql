-- 06 · Analyse par produit : vus, ajoutés au panier, achetés
-- UNNEST(items) éclate le tableau des articles de chaque événement e-commerce.
WITH item_events AS (
  SELECT user_pseudo_id AS uid, event_name, it.item_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`,
       UNNEST(items) AS it
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
    AND event_name IN ('view_item', 'add_to_cart', 'purchase')
    AND it.item_name NOT IN ('(not set)', '')
),
per_item AS (
  SELECT
    item_name,
    COUNT(DISTINCT IF(event_name = 'view_item', uid, NULL))   AS viewers,
    COUNT(DISTINCT IF(event_name = 'add_to_cart', uid, NULL)) AS adders,
    COUNT(DISTINCT IF(event_name = 'purchase', uid, NULL))    AS buyers
  FROM item_events
  GROUP BY item_name
)
SELECT
  item_name,
  viewers,
  adders,
  buyers,
  ROUND(100 * SAFE_DIVIDE(adders, viewers), 1) AS pct_view_to_cart,
  RANK() OVER (ORDER BY viewers DESC) AS rank_views,
  RANK() OVER (ORDER BY adders DESC)  AS rank_cart
FROM per_item
WHERE viewers >= 1000          -- produits avec assez de trafic pour être comparés
ORDER BY viewers DESC
LIMIT 50;                      -- top 50 des produits les plus vus
