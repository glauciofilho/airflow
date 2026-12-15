#!/bin/bash
set -e

airflow db migrate

# Pools da DAG uau_etl (repositório airflow-dags): extrações simultâneas no SQL Server do UAU e
# um processo dbt por vez (o catálogo DuckDB é um arquivo único).
airflow pools set uau_bronze 4 "uau_etl: extrações simultâneas do UAU"
airflow pools set uau_dbt 1 "uau_etl: um dbt por vez (catálogo DuckDB)"

airflow api-server --port 8080 &
airflow scheduler &
airflow dag-processor &
airflow triggerer &

trap 'kill $(jobs -p) 2>/dev/null' TERM INT
wait -n
exit $?
