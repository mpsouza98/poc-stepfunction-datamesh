import os
import json
import boto3
import re

SFN_CLIENT = boto3.client("stepfunctions")

otdate_regex = re.compile(r"(20\d{6})")  # simplistic yyyymmdd inside key prefix

def lambda_handler(event, context):
    # Extract ODATE(s) from S3 event object keys and start Step Function executions
    state_machine_arn = os.environ.get("STATE_MACHINE_ARN")
    if not state_machine_arn:
        return {"status": "missing STATE_MACHINE_ARN env"}

    executions = []
    for record in event.get("Records", []):
        if record.get("eventSource") != "aws:s3":
            continue
        key = record["s3"]["object"]["key"]
        match = otdate_regex.search(key)
        if not match:
            continue
        odate = match.group(1)
        input_payload = {"odate": odate}
        resp = SFN_CLIENT.start_execution(
            stateMachineArn=state_machine_arn,
            name=f"odate-{odate}-{context.aws_request_id[:8]}",
            input=json.dumps(input_payload)
        )
        executions.append({"odate": odate, "executionArn": resp["executionArn"]})

    return {"started": executions}
