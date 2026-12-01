-- 04 · Chiffre d'affaires, transactions et taux de conversion par support (medium) et par appareil
-- traffic_source = support d'acquisition du premier contact de l'utilisateur
-- Une session = user_pseudo_id + ga_session_id (lu avec UNNEST)
WITH s AS (
  SELECT
    user_pseudo_id AS u,
    traffic_source.medium AS med,
    device.category AS dev,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS sid,
    event_name AS ev,
    ecommerce.transaction_id AS tid,
    ecommerce.purchase_revenue_in_usd AS rev
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
),
agg AS (
  SELECT 'medium' AS dimension, med AS value, u, sid, ev, tid, rev FROM s
  UNION ALL SELECT 'device', dev, u, sid, ev, tid, rev FROM s
  UNION ALL SELECT 'total', 'all', u, sid, ev, tid, rev FROM s
)
SELECT
  dimension,
  value,
  COUNT(DISTINCT u) AS users,
  COUNT(DISTINCT CONCAT(u, '-', CAST(sid AS STRING))) AS sessions,
  COUNT(DISTINCT IF(ev = 'purchase', tid, NULL)) AS transactions,
  ROUND(SUM(IF(ev = 'purchase', rev, 0)), 0) AS revenue_usd,
  ROUND(100 * SAFE_DIVIDE(COUNT(DISTINCT IF(ev = 'purchase', tid, NULL)),
                          COUNT(DISTINCT CONCAT(u, '-', CAST(sid AS STRING)))), 2) AS conv_rate_pct
FROM agg
GROUP BY dimension, value
ORDER BY dimension, revenue_usd DESC;
