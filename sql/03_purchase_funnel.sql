-- 03 · Funnel d'achat : produit vu → panier → paiement → achat
-- Comptage en utilisateurs uniques, global puis par appareil
WITH steps AS (
  SELECT
    user_pseudo_id,
    device.category AS dev,
    MAX(IF(event_name = 'view_item',      1, 0)) AS viewed,
    MAX(IF(event_name = 'add_to_cart',    1, 0)) AS carted,
    MAX(IF(event_name = 'begin_checkout', 1, 0)) AS checkout,
    MAX(IF(event_name = 'purchase',       1, 0)) AS purchased
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  GROUP BY user_pseudo_id, dev
)
SELECT
  IFNULL(dev, 'TOTAL')                          AS device,
  SUM(viewed)                                   AS view_item,
  SUM(carted)                                   AS add_to_cart,
  SUM(checkout)                                 AS begin_checkout,
  SUM(purchased)                                AS purchase,
  ROUND(100 * SAFE_DIVIDE(SUM(carted),    SUM(viewed)),   1) AS pct_view_to_cart,
  ROUND(100 * SAFE_DIVIDE(SUM(checkout),  SUM(carted)),   1) AS pct_cart_to_checkout,
  ROUND(100 * SAFE_DIVIDE(SUM(purchased), SUM(checkout)), 1) AS pct_checkout_to_purchase,
  ROUND(100 * SAFE_DIVIDE(SUM(purchased), SUM(viewed)),   2) AS pct_view_to_purchase
FROM steps
GROUP BY ROLLUP(dev)
ORDER BY view_item DESC;
