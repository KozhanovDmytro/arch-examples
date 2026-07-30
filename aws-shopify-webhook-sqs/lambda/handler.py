import base64
import hashlib
import hmac
import json
import os

import boto3


def response(status_code, message):
    body = {"status": message} if 200 <= status_code < 300 else {"error": message}

    return {
        "statusCode": status_code,
        "headers": {"content-type": "application/json"},
        "body": json.dumps(body),
    }


def lambda_handler(event, context):
    body = event.get("body", "")
    raw_body = base64.b64decode(body) if event.get("isBase64Encoded") is True else body.encode("utf-8")
    headers = {name.lower(): value for name, value in event.get("headers", {}).items()}

    signature = headers.get("x-shopify-hmac-sha256")
    expected_signature = base64.b64encode(
        hmac.new(
            os.environ["SHOPIFY_APP_SECRET"].encode("utf-8"),
            raw_body,
            hashlib.sha256,
        ).digest()
    ).decode("utf-8")

    if not signature or not hmac.compare_digest(expected_signature, signature):
        return response(401, "invalid_hmac")

    try:
        result = boto3.client("sqs").send_message(
            QueueUrl=os.environ["SQS_QUEUE_URL"],
            MessageBody=raw_body.decode("utf-8"),
        )
    except Exception:
        return response(500, "sqs_failed")

    if not result.get("MessageId"):
        return response(500, "sqs_failed")

    return response(200, "accepted")
