"""Process SQS jobs with Amazon Bedrock.

Each SQS message body is JSON: {"prompt": "...", "system": "optional system prompt"}.
Failed messages are reported back to SQS (ReportBatchItemFailures), so only
they are retried and, after max_receive_count attempts, moved to the DLQ.
"""

import json
import logging
import os

import boto3
from botocore.config import Config

logger = logging.getLogger()
logger.setLevel(os.environ.get("LOG_LEVEL", "INFO"))

MODEL_ID = os.environ["BEDROCK_MODEL_ID"]
# Always set maxTokens: left unset it defaults to the model maximum and
# reserves far more quota than needed, which causes throttling.
MAX_TOKENS = int(os.environ.get("BEDROCK_MAX_TOKENS", "1024"))
GUARDRAIL_ID = os.environ.get("GUARDRAIL_ID")
GUARDRAIL_VERSION = os.environ.get("GUARDRAIL_VERSION")

# Created once per container and reused across invocations.
bedrock = boto3.client(
    "bedrock-runtime",
    config=Config(retries={"max_attempts": 5, "mode": "adaptive"}),
)


def _converse(prompt: str, system: str | None) -> str:
    request = {
        "modelId": MODEL_ID,
        "messages": [{"role": "user", "content": [{"text": prompt}]}],
        "inferenceConfig": {"maxTokens": MAX_TOKENS},
    }
    if system:
        request["system"] = [{"text": system}]
    if GUARDRAIL_ID and GUARDRAIL_VERSION:
        request["guardrailConfig"] = {
            "guardrailIdentifier": GUARDRAIL_ID,
            "guardrailVersion": GUARDRAIL_VERSION,
        }

    response = bedrock.converse(**request)
    blocks = response["output"]["message"]["content"]
    return "".join(block.get("text", "") for block in blocks)


def lambda_handler(event, context):
    failures = []

    for record in event.get("Records", []):
        message_id = record["messageId"]
        try:
            body = json.loads(record["body"])
            prompt = body["prompt"]
            answer = _converse(prompt, body.get("system"))
            # Replace this with your own handling (store in S3/DynamoDB, publish, ...).
            logger.info(json.dumps({"messageId": message_id, "answer": answer}))
        except Exception:
            logger.exception("Failed to process message %s", message_id)
            failures.append({"itemIdentifier": message_id})

    return {"batchItemFailures": failures}
