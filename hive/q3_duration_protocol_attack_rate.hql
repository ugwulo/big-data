-- Q3: What is the attack rate by flow-duration bucket and protocol group?
-- Functions: CASE, IF, COALESCE (conditional) | lower, trim (string) | ROUND (math)
-- Constructs: CTE, conditional aggregation, HAVING
USE unsw;

WITH classified AS (
  SELECT
    CASE
      WHEN COALESCE(dur, 0) = 0 THEN '1: zero'
      WHEN dur < 0.1            THEN '2: <0.1 s'
      WHEN dur < 1              THEN '3: 0.1-1 s'
      WHEN dur < 10             THEN '4: 1-10 s'
      WHEN dur < 60             THEN '5: 10-60 s'
      ELSE                           '6: >=60 s'
    END AS dur_bucket,
    CASE WHEN lower(trim(proto)) IN ('tcp', 'udp', 'icmp')
         THEN lower(trim(proto)) ELSE 'other' END AS proto_group,
    IF(label = 1, 1, 0) AS is_attack
  FROM ${hivevar:tbl}
)
SELECT
  dur_bucket,
  proto_group,
  COUNT(*)                                          AS flows,
  SUM(is_attack)                                    AS attack_flows,
  ROUND(100.0 * SUM(is_attack) / COUNT(*), 2)       AS attack_rate_pct
FROM classified
GROUP BY dur_bucket, proto_group
HAVING COUNT(*) >= 1000
ORDER BY dur_bucket, proto_group;