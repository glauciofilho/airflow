FROM apache/airflow:3.4.0-python3.13

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir \
    "apache-airflow==$(python -c 'import airflow; print(airflow.__version__)')" \
    -r /tmp/requirements.txt

# dbt em virtualenv próprio, chamado pela DAG uau_etl (repositório airflow-dags).
USER root
RUN mkdir -p /opt/dbt-venv /opt/airflow/data \
    && chown -R airflow:0 /opt/dbt-venv /opt/airflow/data
USER airflow

# Extensões do DuckDB são baixadas no build, para o dbt não depender de internet em runtime.
COPY requirements-dbt.txt /tmp/requirements-dbt.txt
RUN python -m venv /opt/dbt-venv \
    && /opt/dbt-venv/bin/pip install --no-cache-dir -r /tmp/requirements-dbt.txt \
    && /opt/dbt-venv/bin/python -c "import duckdb; c = duckdb.connect(); [c.install_extension(e) for e in ('httpfs', 'postgres')]"

# DBT_VAGAS: quantos dbt rodam ao mesmo tempo. Define o tamanho do pool uau_dbt_paralelo (entrypoint.sh) e
# a fração da memória que cada dbt pode usar (datalake_comum.py, no repositório airflow-dags).
ENV DBT_BIN=/opt/dbt-venv/bin/dbt \
    DBT_VAGAS=4 \
    DBT_DUCKDB_PATH=/opt/airflow/data/datalake.duckdb

COPY --chown=airflow:0 --chmod=755 entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
