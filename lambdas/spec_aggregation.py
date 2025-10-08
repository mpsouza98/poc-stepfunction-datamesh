import os
import json
import boto3
import datetime as dt
from typing import List

ATHENA = boto3.client("athena")
GLUE = boto3.client("glue")
SNS = boto3.client("sns")

WORKGROUP = os.environ.get("ATHENA_WORKGROUP", "primary")
DATABASE = os.environ.get("SPEC_DATABASE", "spec_db")
SPEC_TABLE = os.environ.get("SPEC_TABLE", "spec_aggregated")
OUTPUT_S3 = os.environ.get("ATHENA_OUTPUT")
SNS_TOPIC_ARN = os.environ.get("ALERTS_TOPIC_ARN")
SOT_DATABASE = os.environ.get("SOT_DATABASE")

BUSINESS_DAYS_WINDOW = int(os.environ.get("BUSINESS_DAYS_WINDOW", "5"))


def is_business_day(d: dt.date) -> bool:
    return d.weekday() < 5


def last_business_days(ref: dt.date, window: int) -> List[dt.date]:
    days = []
    cur = ref
    while len(days) < window:
        if is_business_day(cur):
            days.append(cur)
        cur = cur - dt.timedelta(days=1)
    return list(reversed(days))


def run_query(query: str) -> str:
    params = {"QueryString": query, "WorkGroup": WORKGROUP}
    # Prefer explicit OUTPUT_S3 env; otherwise rely on workgroup enforced output; if neither, build a temp path.
    if OUTPUT_S3:
        params["ResultConfiguration"] = {"OutputLocation": OUTPUT_S3.rstrip('/') + '/'}
    execution = ATHENA.start_query_execution(**params)
    return execution["QueryExecutionId"]


def lambda_handler(event, context):
    today = dt.date.today()
    business_days = last_business_days(today, BUSINESS_DAYS_WINDOW)

    # Example aggregation joining SOT sample: (Simplistic) create a SPEC table if not exists
    create_table = f"""
    CREATE TABLE IF NOT EXISTS {DATABASE}.{SPEC_TABLE} (
        processing_date string,
        row_count int
    )
    PARTITIONED BY (ano_rfrc string, mes_rfrc string, dia_rfrc string)
    LOCATION 's3://{os.environ.get('SPEC_BUCKET')}/analytics/{SPEC_TABLE}/'
    TBLPROPERTIES ('table_type'='ICEBERG')
    """.strip()

    run_query(create_table)

    inserted = []
    # Helper to quote database if it has characters não permitidos sem aspas
    def quote_identifier(name: str) -> str:
        import re
        if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", name):
            return name
        return f'"{name}"'

    quoted_sot_db = quote_identifier(SOT_DATABASE) if SOT_DATABASE else SOT_DATABASE

    for d in business_days:
        year = d.strftime('%Y')
        month = d.strftime('%m')
        day = d.strftime('%d')
        partition_exists_q = f"SHOW PARTITIONS {DATABASE}.{SPEC_TABLE}"
        qid = run_query(partition_exists_q)
        # We are not waiting for completion here (PoC simplification)
        insert_q = f"""
        INSERT INTO {DATABASE}.{SPEC_TABLE}
        SELECT processing_date, COUNT(1) as row_count, '{year}' as ano_rfrc, '{month}' as mes_rfrc, '{day}' as dia_rfrc
        FROM {quoted_sot_db}.sot_sample
        WHERE processing_date = '{year}{month}{day}'
        GROUP BY processing_date
        """.strip()
        run_query(insert_q)
        inserted.append(f"{year}-{month}-{day}")

    return {"inserted_partitions": inserted}
