# Hive Work
N.B: The public UNSW-NB15 release has about 2.54M records as against 10M mentioned by the brief.

# Validate that Hive responds
docker compose exec hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 -e "show databases;"

# Step 1: restructure the HDFS folder. A Hive external table points at a directory, not a file. Put the CSV in its own folder so later outputs (like Spark's Parquet) don't get swept in:
docker compose exec namenode hdfs dfs -mkdir -p /data/unsw/raw
docker compose exec namenode hdfs dfs -put /data/UNSW-NB15.csv /data/unsw/raw
docker compose exec namenode hdfs dfs -ls -h /data/unsw/raw

# verify every row has the same field count (49 expected)
docker compose exec -T namenode hdfs dfs -cat /data/unsw/UNSW-NB15.csv | awk -F, '{print NF}' | sort | uniq -c


# Step 2: build the schema from your features file. Order must match the CSV column order exactly. Skeleton:

docker compose exec hive-server bash /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000

CREATE DATABASE IF NOT EXISTS unsw;
USE unsw;

CREATE EXTERNAL TABLE flows_raw (
    srcip STRING,
    sport STRING,
    dstip STRING,
    dsport STRING,
    proto STRING,
    state STRING,
    dur DOUBLE,
    sbytes BIGINT,
    dbytes BIGINT,
    sttl BIGINT,
    dttl BIGINT,
    sloss BIGINT,
    dloss BIGINT,
    service STRING,
    Sload DOUBLE,
    Dload DOUBLE,
    Spkts BIGINT,
    Dpkts BIGINT,
    swin BIGINT,
    dwin BIGINT,
    stcpb BIGINT,
    dtcpb BIGINT,
    smeansz BIGINT,
    dmeansz BIGINT,
    trans_depth BIGINT,
    res_bdy_len BIGINT,
    Sjit DOUBLE,
    Djit DOUBLE,
    Stime BIGINT,
    Ltime BIGINT,
    Sintpkt DOUBLE,
    Dintpkt DOUBLE,
    tcprtt DOUBLE,
    synack DOUBLE,
    ackdat DOUBLE,
    is_sm_ips_ports INT,
    ct_state_ttl BIGINT,
    ct_flw_http_mthd BIGINT,
    is_ftp_login INT,
    ct_ftp_cmd BIGINT,
    ct_srv_src BIGINT,
    ct_srv_dst BIGINT,
    ct_dst_ltm BIGINT,
    ct_src_ltm BIGINT,
    ct_src_dport_ltm BIGINT,
    ct_dst_sport_ltm BIGINT,
    ct_dst_src_ltm BIGINT,
    attack_cat STRING,
    Label INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/data/unsw/raw/';


# inspect actual records
SELECT * FROM flows_raw LIMIT 5;

# Step 3: Step 3: create the curated ORC table

CREATE TABLE IF NOT EXISTS flows STORED AS ORC AS
SELECT
    TRIM(srcip) AS srcip,
    CASE 
        WHEN LOWER(TRIM(sport)) LIKE '0x%' THEN CONV(SUBSTR(TRIM(sport), 3), 16, 10)
        ELSE CAST(TRIM(sport) AS INT)
    END AS sport,
    TRIM(dstip) AS dstip,
    CASE 
        WHEN LOWER(TRIM(dsport)) LIKE '0x%' THEN CONV(SUBSTR(TRIM(dsport), 3), 16, 10)
        ELSE CAST(TRIM(dsport) AS INT)
    END AS dsport,
    LOWER(TRIM(proto)) AS proto,
    UPPER(TRIM(state)) AS state,
    dur,
    sbytes,
    dbytes,
    sttl,
    dttl,
    sloss,
    dloss,
    NULLIF(LOWER(TRIM(service)), '-') AS service,
    Sload,
    Dload,
    Spkts,
    Dpkts,
    swin,
    dwin,
    stcpb,
    dtcpb,
    smeansz,
    dmeansz,
    trans_depth,
    res_bdy_len,
    Sjit,
    Djit,
    CAST(FROM_UNIXTIME(Stime) AS TIMESTAMP) AS Stime,
    CAST(FROM_UNIXTIME(Ltime) AS TIMESTAMP) AS Ltime,
    Sintpkt,
    Dintpkt,
    tcprtt,
    synack,
    ackdat,
    is_sm_ips_ports,
    ct_state_ttl,
    ct_flw_http_mthd,
    is_ftp_login,
    ct_ftp_cmd,
    ct_srv_src,
    ct_srv_dst,
    ct_dst_ltm,
    ct_src_ltm,
    ct_src_dport_ltm,
    ct_dst_sport_ltm,
    ct_dst_src_ltm,
    CASE 
        WHEN TRIM(LOWER(attack_cat)) IN ('backdoor', 'backdoors') THEN 'backdoors'
        ELSE COALESCE(NULLIF(TRIM(LOWER(attack_cat)), ''), 'normal')
    END AS attack_cat,
    Label
FROM flows_raw
WHERE Label IS NOT NULL;

# Sanity Checks
-- 1. Verify row count and check attack_cat normalization
SELECT attack_cat, COUNT(*) AS row_count
FROM flows
GROUP BY attack_cat
ORDER BY row_count DESC;

-- 2. Check timestamps, ports, and services
SELECT srcip, sport, dstip, dsport, service, Stime, Ltime, attack_cat
FROM flows
LIMIT 5;

BL="docker compose exec -T hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000"

# a) what category labels actually exist (look for variants and stray spaces)
$BL -e "USE unsw; SELECT concat('[', attack_cat, ']') AS cat, COUNT(*) AS n FROM flows GROUP BY attack_cat ORDER BY n DESC;"

# b) time range of the capture (and sanity-check the time zone)
$BL -e "USE unsw; SELECT from_unixtime(MIN(CAST(stime AS BIGINT))) AS first_flow, from_unixtime(MAX(CAST(stime AS BIGINT))) AS last_flow FROM flows;"

# c) does the hour extraction behave?
$BL -e "USE unsw; SELECT stime, from_unixtime(CAST(stime AS BIGINT)) AS ts, hour(from_unixtime(CAST(stime AS BIGINT))) AS hr FROM flows LIMIT 5;"

# Time a query on flows_raw versus flows, and keep both timings for 2.1 and 2.6.
SELECT proto, COUNT(*) AS cnt, AVG(sbytes) AS avg_sbytes, MAX(dur) AS max_dur
FROM flows_raw
WHERE Label = 1
GROUP BY proto;
> 129 rows selected (5.501 seconds)

SELECT proto, COUNT(*) AS cnt, AVG(sbytes) AS avg_sbytes, MAX(dur) AS max_dur
FROM flows
WHERE Label = 1
GROUP BY proto;
> 129 rows selected (3.465 seconds)

# Step 4: make a development sample
CREATE TABLE IF NOT EXISTS flows_sample STORED AS ORC AS
SELECT * FROM flows WHERE rand(42) < 0.02;
> Using rand, not LIMIT. LIMIT takes the first rows, which are time-ordered and would give a biased sample


Q1: attacks by hour

docker compose exec hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 \
  --hivevar tbl=flows -f /hive/q2_volume_by_category.hql

q2_volume_by_category.hql
q3_duration_protocol_attack_rate.hql
q4_top_profiles_per_attack.hql

hiveq() {
  docker compose exec hive-server /opt/hive/bin/beeline \
    -u jdbc:hive2://localhost:10000 \
    --hivevar tbl="${2:-flows_sample}" \
    -f "/hive/$1"
}

docker compose exec hive-server /opt/hive/bin/beeline \
  -u jdbc:hive2://localhost:10000 \
  -e "USE unsw; SELECT COUNT(*) FROM flows_sample;"

# Usage:
hiveq q1_attacks_by_hour.hql               # defaults to flows_sample
hiveq q1_attacks_by_hour.hql flows        # runs against the full flows table


# Evidence run: screenshot this terminal (shows command, query file and the table)
cat hive/q1_attacks_by_hour.hql
time docker compose exec hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 \
  --hivevar tbl=flows -f /hive/q1_attacks_by_hour.hql

# Data run: same query, CSV to disk for charting
docker compose exec -T hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 \
  --hivevar tbl=flows --outputformat=csv2 --silent=true \
  -f /hive/q4_top_profiles_per_attack.hql > results/q4.csv

head results/q1.csv