-- Q2: Traffic volume profile per attack category
-- Functions: AVG, STDDEV_POP, PERCENTILE_APPROX, ROUND, LOG10 (math) | NULLIF, CASE (conditional) | TRIM (string)
USE unsw;

WITH base AS (
  SELECT
    CASE WHEN attack_cat IS NULL OR TRIM(attack_cat) = '' THEN 'Normal'
         ELSE TRIM(attack_cat) END      AS category,
    sbytes + dbytes                      AS total_bytes,
    spkts  + dpkts                       AS total_pkts
  FROM ${hivevar:tbl}
)
SELECT
  category,
  COUNT(*)                                              AS flows,
  ROUND(AVG(total_bytes), 1)                            AS avg_bytes,
  ROUND(STDDEV_POP(total_bytes), 1)                     AS sd_bytes,
  ROUND(PERCENTILE_APPROX(total_bytes, 0.5), 1)         AS median_bytes,
  ROUND(PERCENTILE_APPROX(total_bytes, 0.95), 1)        AS p95_bytes,
  ROUND(SUM(total_bytes) / NULLIF(SUM(total_pkts), 0), 1) AS bytes_per_pkt,
  ROUND(LOG10(AVG(total_bytes) + 1), 2)                 AS log10_avg_bytes
FROM base
GROUP BY category
HAVING COUNT(*) >= 100
ORDER BY avg_bytes DESC;