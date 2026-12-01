-- 07 · Nouveaux visiteurs vs visiteurs qui reviennent
-- ga_session_number = 1 → 1re session de l'utilisateur (« new »), sinon « returning ».
-- Conversion = part des sessions avec au moins un achat.
-- Panier moyen = CA / sessions avec achat (les transaction_id du dataset anonymisé
-- se répètent entre sessions, on ne s'appuie donc pas dessus ici).
WITH sessions AS (
  SELECT
    user_pseudo_id AS uid,
    (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS sid,
    MAX((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_number')) AS session_number,
    COUNTIF(event_name = 'purchase') > 0 AS has_purchase,
    SUM(IF(event_name = 'purchase', ecommerce.purchase_revenue_in_usd, 0)) AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  GROUP BY uid, sid
)
SELECT
  IF(session_number = 1, 'new', 'returning') AS visitor_type,
  COUNT(*) AS sessions,
  COUNTIF(has_purchase) AS purchasing_sessions,
  ROUND(SUM(revenue)) AS revenue_usd,
  ROUND(100 * COUNTIF(has_purchase) / COUNT(*), 2) AS conv_rate_pct,
  ROUND(SUM(revenue) / NULLIF(COUNTIF(has_purchase), 0), 2) AS avg_basket_usd,
  ROUND(SUM(revenue) / COUNT(*), 2) AS revenue_per_session
FROM sessions
WHERE session_number IS NOT NULL
GROUP BY visitor_type
ORDER BY visitor_type;
