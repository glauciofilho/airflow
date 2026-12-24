#!/bin/bash
set -e

airflow db migrate

# Pools das DAGs do datalake (repositório airflow-dags): extrações simultâneas no SQL Server do UAU e dbt.
# uau_dbt_paralelo: DBT_VAGAS golds ao mesmo tempo; o silver do UAU ocupa todas as vagas e roda sozinho.
# uau_dbt: um dbt por vez, para a versão das DAGs que ainda usa um arquivo DuckDB único ou DBT_VAGAS=1.
airflow pools set uau_bronze 4 "uau_etl: extrações simultâneas do UAU"
airflow pools set uau_dbt 1 "uau_etl: um dbt por vez (catálogo DuckDB)"
airflow pools set uau_dbt_paralelo "${DBT_VAGAS:-4}" "datalake: dbt simultâneos (DBT_VAGAS)"

airflow api-server --port 8080 &
airflow scheduler &
airflow dag-processor &
airflow triggerer &

trap 'kill $(jobs -p) 2>/dev/null' TERM INT
wait -n
exit $?
