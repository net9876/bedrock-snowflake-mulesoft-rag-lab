# Architecture

This lab demonstrates an enterprise-style RAG flow for a regulated lending use case using AWS Bedrock, Snowflake, MuleSoft, and Python.

```mermaid
flowchart LR
    User["User / Eval Harness"] --> Python["Python RAG App"]
    Python --> Mule["MuleSoft API"]
    Mule --> Snowflake[("Snowflake")]
    Snowflake --> Mule
    Mule --> Python
    Python --> Bedrock["AWS Bedrock"]
    Bedrock --> Python
    Python --> Result["Answer + Eval Result"]
    Python --> Mule
    Mule --> EvalTable[("Snowflake EVAL_RESULTS")]
```

## Main Flow

1. The user or evaluation harness sends a lending-related question.
2. The Python RAG application calls the MuleSoft API.
3. MuleSoft queries Snowflake directly for approved policy context, borrower-safe data, payment-safe data, or evaluation logging.
4. Python builds the final grounded prompt.
5. AWS Bedrock generates the answer.
6. The evaluation harness validates the answer against safety and policy expectations.
7. Evaluation results are written back to Snowflake through MuleSoft.

## Implemented MuleSoft Endpoints

```text
GET  /api/health
GET  /api/policies/search
GET  /api/payments/{borrower_id}/latest
GET  /api/borrowers/{borrower_id}/safe-summary
POST /api/eval-results
```

## Data Stores

```text
Snowflake database: BEDROCK_LAB
Snowflake schema:   RAG

Tables:
- POLICY_CHUNKS
- BORROWER_SAFE_PROFILE
- EVAL_RESULTS
```