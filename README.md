[![Gitter chat](https://badges.gitter.im/gitterHQ/gitter.png)](https://gitter.im/big-data-europe/Lobby)

# docker-hive

This is a docker container for Apache Hive 2.3.2. It is based on https://github.com/big-data-europe/docker-hadoop so check there for Hadoop configurations.
This deploys Hive and starts a hiveserver2 on port 10000.
Metastore is running with a connection to postgresql database.
The hive configuration is performed with HIVE_SITE_CONF_ variables (see hadoop-hive.env for an example).

To run Hive with postgresql metastore:
```
    docker-compose up -d
    docker compose up -d --build
    docker compose build --no-cache jupyter
    docker compose --profile cluster up -d
```

# 1. HDFS healthy (UI also at http://localhost:50070)
docker compose exec namenode hdfs dfsadmin -report | head -20

# 2. Load the dataset into HDFS (substitute your CSV's filename)
docker compose exec namenode hdfs dfs -mkdir -p /data/unsw
docker compose exec namenode hdfs dfs -put /data/UNSW-NB15.csv /data/unsw/
docker compose exec namenode hdfs dfs -ls -h /data/unsw

# 3. Hive responds
docker compose exec hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 -e "show databases;"

## Testing
Load data into Hive:
```
  $ docker compose exec hive-server bash
  # /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000
  > CREATE TABLE pokes (foo INT, bar STRING);
  > LOAD DATA LOCAL INPATH '/opt/hive/examples/files/kv1.txt' OVERWRITE INTO TABLE pokes;
```

# Run Hive Queries
docker compose exec hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 \
  --outputformat=csv2 --silent=true -f /hive/q1_attacks_by_hour.hql > results/q1.csv



bigdata/
├── docker-compose.yml
├── hadoop-hive.env
├── jupyter/Dockerfile
├── data/          # UNSW-NB15 CSVs (gitignored)
├── hive/          # .hql scripts (version-controlled evidence)
├── results/       # Hive query outputs as CSV
├── notebooks/
├── figures/       # exported PNG/SVG for report + slides
└── .gitignore