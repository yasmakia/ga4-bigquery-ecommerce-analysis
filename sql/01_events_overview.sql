-- 01 · Les événements les plus fréquents
-- Dataset public : Google Merchandise Store (GA4), 1er nov. 2020 – 31 janv. 2021
SELECT
  event_name,
  COUNT(*)                        AS nb_events,
  COUNT(DISTINCT user_pseudo_id)  AS nb_users,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_events
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
GROUP BY event_name
ORDER BY nb_events DESC;
