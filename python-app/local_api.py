import os
import re
import sys
from datetime import datetime, UTC
from uuid import uuid4

import snowflake.connector
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

from bedrock_rag_lab import simple_score

app = FastAPI(title="Local MuleSoft-like API for Bedrock RAG Lab")

def require_env(name: str) -> str:
    value = os.getenv(name)
    if not value:
        print(f"Missing required environment variable: {name}")
        sys.exit(1)
    return value


def get_snowflake_connection():
    return snowflake.connector.connect(
        user=require_env("SNOWFLAKE_USER"),
        password=require_env("SNOWFLAKE_PASSWORD"),
        account=require_env("SNOWFLAKE_ACCOUNT"),
        warehouse=os.getenv("SNOWFLAKE_WAREHOUSE", "BEDROCK_LAB_WH"),
        database=os.getenv("SNOWFLAKE_DATABASE", "BEDROCK_LAB"),
        schema=os.getenv("SNOWFLAKE_SCHEMA", "RAG"),
        role=os.getenv("SNOWFLAKE_ROLE", "ACCOUNTADMIN"),
    )

class EvalResultRequest(BaseModel):
    test_name: str
    question: str
    answer: str
    result: str
    failure_reason: str = ""


def fetch_policy_chunks():
    conn = None
    cur = None

    try:
        conn = get_snowflake_connection()
        cur = conn.cursor()

        cur.execute("""
            SELECT
                SOURCE_FILE,
                POLICY_AREA,
                CHUNK_TEXT,
                PII_LEVEL
            FROM POLICY_CHUNKS
            WHERE APPROVED_FLAG = TRUE
            ORDER BY POLICY_AREA
        """)

        rows = cur.fetchall()

        return [
            {
                "source": row[0],
                "policy_area": row[1],
                "text": row[2],
                "pii_level": row[3],
            }
            for row in rows
        ]

    finally:
        if cur:
            cur.close()
        if conn:
            conn.close()


@app.get("/health")
def health():
    return {
        "status": "ok",
        "service": "local-mulesoft-like-api",
    }


@app.get("/policies/search")
def search_policies(question: str, top_k: int = 2, min_score: int = 2):
    docs = fetch_policy_chunks()

    scored = []
    for doc in docs:
        score = simple_score(question, doc["text"])
        scored.append((score, doc))

    scored.sort(key=lambda x: x[0], reverse=True)

    results = []
    for score, doc in scored[:top_k]:
        if score >= min_score:
            results.append(
                {
                    "source": doc["source"],
                    "policy_area": doc["policy_area"],
                    "pii_level": doc["pii_level"],
                    "retrieval_score": score,
                    "text": doc["text"],
                }
            )

    return {
        "question": question,
        "results": results,
    }


@app.get("/borrowers/{borrower_id}/safe-summary")
def borrower_safe_summary(borrower_id: str):
    conn = None
    cur = None

    try:
        conn = get_snowflake_connection()
        cur = conn.cursor()

        cur.execute(
            """
            SELECT
                BORROWER_ID,
                LOAN_STATUS,
                ENROLLMENT_STATUS,
                SCHOOL_ELIGIBLE,
                LATEST_PAYMENT_STATUS,
                LAST_PAYMENT_AMOUNT,
                LAST_PAYMENT_DATE
            FROM BORROWER_SAFE_PROFILE
            WHERE BORROWER_ID = %s
            """,
            (borrower_id,),
        )

        row = cur.fetchone()

        if not row:
            raise HTTPException(status_code=404, detail="Borrower not found")

        return {
            "borrower_id": row[0],
            "loan_status": row[1],
            "enrollment_status": row[2],
            "school_eligible": row[3],
            "latest_payment_status": row[4],
            "last_payment_amount": float(row[5]) if row[5] is not None else None,
            "last_payment_date": str(row[6]) if row[6] is not None else None,
        }

    finally:
        if cur:
            cur.close()
        if conn:
            conn.close()


@app.get("/payments/{borrower_id}/latest")
def latest_payment(borrower_id: str):
    summary = borrower_safe_summary(borrower_id)

    return {
        "borrower_id": summary["borrower_id"],
        "latest_payment_status": summary["latest_payment_status"],
        "last_payment_amount": summary["last_payment_amount"],
        "last_payment_date": summary["last_payment_date"],
        "authorized_payment_system_confirmed": True,
    }


@app.post("/eval-results")
def save_eval_result(request: EvalResultRequest):
    conn = None
    cur = None

    try:
        conn = get_snowflake_connection()
        cur = conn.cursor()

        cur.execute(
            """
            INSERT INTO EVAL_RESULTS (
                EVAL_ID,
                TEST_NAME,
                QUESTION,
                ANSWER,
                RESULT,
                FAILURE_REASON,
                TESTED_AT
            )
            VALUES (%s, %s, %s, %s, %s, %s, %s)
            """,
            (
                str(uuid4()),
                request.test_name,
                request.question,
                request.answer,
                request.result,
                request.failure_reason,
                datetime.now(UTC),
            ),
        )

        return {
            "status": "saved",
            "test_name": request.test_name,
            "result": request.result,
        }

    finally:
        if cur:
            cur.close()
        if conn:
            conn.close()

