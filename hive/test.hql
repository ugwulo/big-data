docker compose exec hive-server /opt/hive/bin/beeline -u jdbc:hive2://localhost:10000 \
  --outputformat=csv2 --silent=true -f /hive/q1_attacks_by_hour.hql > results/q1.csv