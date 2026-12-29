-- Q4: What are the top 3 attacker host / service-protocol profiles per attack category
-- Functions: trim, lower, regexp_extract, concat, concat_ws (string) | CAST (type) | CASE (conditional) | ROUND (math)
-- Constructs: 3 chained CTEs, RANK() and SUM() window functions, filter on window result
USE unsw;

WITH cleaned AS (
  SELECT
    CASE WHEN attack_cat IS NULL OR trim(CAST(attack_cat AS STRING)) = '' THEN 'normal'
         ELSE lower(trim(CAST(attack_cat AS STRING))) END AS category,
    CASE WHEN service IS NULL OR trim(CAST(service AS STRING)) IN ('-', '') THEN 'none'
         ELSE lower(trim(CAST(service AS STRING))) END AS svc,
    lower(trim(CAST(proto AS STRING))) AS protocol,
    -- Extract full valid IPv4 address (preserving host octet instead of masking to /24)
    CASE WHEN regexp_extract(trim(CAST(srcip AS STRING)), '^([0-9]+[.][0-9]+[.][0-9]+[.][0-9]+)$', 1) = '' THEN 'unknown'
         ELSE regexp_extract(trim(CAST(srcip AS STRING)), '^([0-9]+[.][0-9]+[.][0-9]+[.][0-9]+)$', 1) END AS host_ip
  FROM ${hivevar:tbl}
),
profiles AS (
  SELECT category,
         concat_ws(' @ ', concat(svc, '/', protocol), host_ip) AS profile,
         COUNT(*) AS flows
  FROM cleaned
  WHERE category <> 'normal'
  GROUP BY category, concat_ws(' @ ', concat(svc, '/', protocol), host_ip)
),
ranked AS (
  SELECT category, profile, flows,
         RANK() OVER (PARTITION BY category ORDER BY flows DESC)               AS rnk,
         ROUND(100.0 * flows / SUM(flows) OVER (PARTITION BY category), 2)     AS pct_of_category
  FROM profiles
)
SELECT category, rnk, profile, flows, pct_of_category
FROM ranked
WHERE rnk <= 3
ORDER BY category, rnk;
