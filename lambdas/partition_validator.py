import os
import boto3
import datetime as dt

ATHENA = boto3.client("athena")
SNS = boto3.client("sns")

WORKGROUP = os.environ.get("ATHENA_WORKGROUP", "primary")
DATABASE = os.environ.get("SPEC_DATABASE", "spec_db")
SPEC_TABLE = os.environ.get("SPEC_TABLE", "spec_aggregated")
SNS_TOPIC_ARN = os.environ.get("ALERTS_TOPIC_ARN")
MIN_EXPECTED_PARTITIONS = int(os.environ.get("MIN_EXPECTED_PARTITIONS", "1"))


def run_query(query: str) -> str:
    execution = ATHENA.start_query_execution(
        QueryString=query,
        WorkGroup=WORKGROUP,
    )
    return execution["QueryExecutionId"]


def lambda_handler(event, context):
    # Validate today's partition exists (business day) else alert
    today = dt.date.today()
    if today.weekday() >= 5:  # weekend skip
        return {"skipped": True, "reason": "weekend"}

    y = today.strftime('%Y')
    m = today.strftime('%m')
    d = today.strftime('%d')

    show_partitions = f"SHOW PARTITIONS {DATABASE}.{SPEC_TABLE}"
    qid = run_query(show_partitions)
    # PoC simplification: we are not retrieving results; in real impl we'd poll status and fetch output
    # Instead, fire a second query filtering expected partition to force failure if missing
    validate_q = f"SELECT 1 FROM {DATABASE}.{SPEC_TABLE} WHERE ano_rfrc='{y}' AND mes_rfrc='{m}' AND dia_rfrc='{d}' LIMIT 1"
    run_query(validate_q)

    # In a real implementation we would check the result set; here we just send a notification placeholder
    if SNS_TOPIC_ARN:
        SNS.publish(
            TopicArn=SNS_TOPIC_ARN,
            Subject="SPEC Partition Validation (PoC)",
            Message=f"Validation triggered for {y}-{m}-{d}. (Result polling not implemented in PoC)"
        )
    return {"validated_date": f"{y}-{m}-{d}"}
