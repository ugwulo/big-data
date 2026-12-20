SET hive.resultset.use.unique.column.names=false;
USE unsw;

WITH cleaned AS (
    -- Step 1: derive the hour and a tidy category label for every flow
    SELECT
        HOUR(FROM_UNIXTIME(CAST(stime AS BIGINT))) AS hr,
        COALESCE(NULLIF(TRIM(attack_cat), ''), 'Normal') AS category
    FROM ${hivevar:tbl}
),
hourly AS (
    -- Step 2: count flows per (hour, category)
    SELECT hr, category, COUNT(*) AS flow_count
    FROM cleaned
    GROUP BY hr, category
)
-- Step 3: add each row's share of its hour using a window function
SELECT
    hr,
    category,
    flow_count,
    SUM(flow_count) OVER (PARTITION BY hr) AS hour_total,
    ROUND(100.0 * flow_count / SUM(flow_count) OVER (PARTITION BY hr), 2) AS pct_of_hour
FROM hourly
ORDER BY hr, flow_count DESC;