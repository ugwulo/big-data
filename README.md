# docker-hive

This is a docker container for Apache Hive 2.3.2. It is based on https://github.com/big-data-europe/docker-hadoop

To run Hive with postgresql metastore:
```
    docker compose up -d --build
    docker compose --profile cluster up -d
    docker compose --profile cluster down
```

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