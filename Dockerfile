FROM apache/airflow:3.3.2

RUN python -m venv /home/airflow/dbt-venv \
 && /home/airflow/dbt-venv/bin/pip install --no-cache-dir \
      dbt-core==1.12.8 dbt-snowflake==1.12.6

RUN pip install --no-cache-dir \
      boto3 pyarrow \
      apache-airflow-providers-standard \
      apache-airflow-providers-common-sql \
      apache-airflow-providers-snowflake \
      apache-airflow-providers-smtp

COPY dags/ /opt/airflow/dags/
COPY src/ /opt/airflow/capstone_project/src/
COPY sql/ /opt/airflow/capstone_project/sql/

COPY --chown=airflow:0 dbt_cdebite/ /opt/airflow/capstone_project/dbt_cdebite/

ENV CDEBITE_PROJECT_DIR=/opt/airflow/capstone_project

ENV PYTHONPATH=/opt/airflow/capstone_project
