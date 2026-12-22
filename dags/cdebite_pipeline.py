"""CDEBite end-to-end data pipeline.

1. Ingest telemetry from the source S3 bucket into Bronze.
2. Check that all 12 expected datasets exist in Bronze.
3. Load the 12 datasets from Bronze into Snowflake RAW.
4. Check that all 12 Snowflake RAW tables contain rows.
5. Build and test the dbt STAGING, INT (silver) and GOLD models.
6. E-mail on success, or on failure of any working task.

Airbyte (PostgreSQL and Google Sheets) runs independently in Airbyte.
It must have completed before this DAG starts. The Bronze check (step 2)
is the safety net for that hand-over.

Designed for repeatable runs. Actual idempotency depends on the ingestion
script (skips existing files), Snowflake load history (COPY INTO skips
loaded files) and the dbt models (rebuilt from RAW each run).
"""
import logging
import os
from datetime import UTC, datetime, timedelta

from airflow.exceptions import AirflowException
from airflow.providers.common.sql.operators.sql import (
    SQLCheckOperator,
    SQLExecuteQueryOperator,
)
from airflow.providers.smtp.operators.smtp import EmailOperator
from airflow.providers.standard.operators.bash import BashOperator
from airflow.providers.standard.operators.empty import EmptyOperator
from airflow.providers.standard.operators.python import PythonOperator
from airflow.sdk import DAG

logger = logging.getLogger(__name__)

PROJECT_DIR = os.environ.get("CDEBITE_PROJECT_DIR", "/opt/airflow/capstone_project")

BRONZE_BUCKET = os.environ.get("BRONZE_BUCKET", "cdebite-bronze")

SNOWFLAKE_CONN_ID = "snowflake_cdebite"

ALERT_EMAIL = os.environ.get("ALERT_EMAIL_TO", "alerts@example.com")

EXPECTED_BRONZE_PREFIXES = [
    "postgres/users/",
    "postgres/restaurants/",
    "postgres/orders/",
    "postgres/order_items/",
    "postgres/payments/",
    "postgres/couriers/",
    "google_sheets/cdebite_google_sheets_courier_shifts/",
    "google_sheets/cdebite_google_sheets_marketing/",
    "google_sheets/cdebite_google_sheets_restaurant_contracts/",
    "google_sheets/cdebite_google_sheets_support_refunds/",
    "telemetry/app_events/",
    "telemetry/driver_gps_pings/",
]

RAW_NOT_EMPTY_SQL = """
SELECT MIN(row_count) > 0 AS all_tables_loaded
FROM (
    SELECT COUNT(*) AS row_count FROM CDEBITE_DW.RAW.USERS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.RESTAURANTS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.ORDERS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.ORDER_ITEMS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.PAYMENTS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.COURIERS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.COURIER_SHIFTS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.MARKETING_PROMOS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.RESTAURANT_CONTRACTS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.SUPPORT_REFUNDS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.APP_EVENTS
    UNION ALL SELECT COUNT(*) FROM CDEBITE_DW.RAW.DRIVER_GPS_PINGS
)
"""


def validate_bronze_data():

    """Fail if any expected Bronze dataset has no Parquet file.

    Airflow does not run Airbyte, so this confirms Airbyte has delivered
    something for every dataset before we load it.
    """
    
    from src.ingestion.common.aws_clients import get_destination_s3_client

    s3 = get_destination_s3_client()
    paginator = s3.get_paginator("list_objects_v2")
    missing = []

    for prefix in EXPECTED_BRONZE_PREFIXES:
        found = False
        try:
            for page in paginator.paginate(Bucket=BRONZE_BUCKET, Prefix=prefix):
                if any(o["Key"].lower().endswith(".parquet") for o in page.get("Contents", [])):
                    found = True
                    break
        except Exception as exc:
            raise AirflowException(f"Could not inspect Bronze prefix {prefix}: {exc}") from exc
        logger.info("%s: %s", "PASS" if found else "FAIL", prefix)
        if not found:
            missing.append(prefix)

    logger.info(
        "Bronze validation: %s of %s datasets present.",
        len(EXPECTED_BRONZE_PREFIXES) - len(missing),
        len(EXPECTED_BRONZE_PREFIXES),
    )
    if missing:
        raise AirflowException("Bronze validation failed. No Parquet data for: " + ", ".join(missing))


default_args = {
    "owner": "cdebite",
    "retries": 2,
    "retry_delay": timedelta(minutes=2),
}

with DAG(
    dag_id="cdebite_pipeline",
    description="Telemetry ingestion, Bronze check, Snowflake RAW load and check, dbt build.",
    default_args=default_args,
    start_date=datetime(2026, 12, 1, tzinfo=UTC),
    schedule="0 6 * * *",
    catchup=False,
    max_active_runs=1,
    template_searchpath=[PROJECT_DIR],
    tags=["cdebite", "data-engineering", "snowflake", "dbt"],
) as dag:

    start = EmptyOperator(task_id="start_pipeline")

    telemetry_ingestion = BashOperator(
        task_id="telemetry_ingestion",
        bash_command=f"cd {PROJECT_DIR} && python -m src.ingestion.telemetry.run_telemetry_ingestion --execute",
        execution_timeout=timedelta(minutes=45),
    )

    validate_bronze = PythonOperator(
        task_id="validate_bronze",
        python_callable=validate_bronze_data,
        execution_timeout=timedelta(minutes=15),
    )

    load_raw = SQLExecuteQueryOperator(
        task_id="load_raw",
        conn_id=SNOWFLAKE_CONN_ID,
        sql="sql/snowflake_setup/10_load_raw_tables.sql",
        split_statements=True,
        autocommit=True,
        execution_timeout=timedelta(minutes=45),
    )

    validate_raw = SQLCheckOperator(
        task_id="validate_raw",
        conn_id=SNOWFLAKE_CONN_ID,
        sql=RAW_NOT_EMPTY_SQL,
        execution_timeout=timedelta(minutes=30),
    )

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=f"cd {PROJECT_DIR}/dbt_cdebite && /home/airflow/dbt-venv/bin/dbt build --profiles-dir ci",
        execution_timeout=timedelta(hours=1),
    )

    send_success_email = EmailOperator(
        task_id="send_success_email",
        conn_id="email_conn",
        to=ALERT_EMAIL,
        subject="CDEBite pipeline succeeded",
        html_content="<p>The daily CDEBite pipeline completed.</p>",
    )

    send_failure_email = EmailOperator(
        task_id="send_failure_email",
        conn_id="email_conn",
        to=ALERT_EMAIL,
        subject="CDEBite pipeline FAILED",
        html_content="<p>A CDEBite pipeline task failed. Check the Airflow logs.</p>",
        trigger_rule="one_failed",
    )

    end = EmptyOperator(task_id="end_pipeline")

    (
        start
        >> telemetry_ingestion
        >> validate_bronze
        >> load_raw
        >> validate_raw
        >> dbt_build
        >> send_success_email
        >> end
    )

    [telemetry_ingestion, validate_bronze, load_raw, validate_raw, dbt_build] >> send_failure_email
