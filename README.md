# Bedrock + Snowflake + MuleSoft RAG Lab

![AWS Bedrock](https://img.shields.io/badge/AWS-Bedrock-orange)
![Snowflake](https://img.shields.io/badge/Data-Snowflake-blue)
![MuleSoft](https://img.shields.io/badge/API-MuleSoft-blue)
![Python](https://img.shields.io/badge/Python-3.10%2B-blue)
![Status](https://img.shields.io/badge/status-lab%2FMVP-yellow)
![Data](https://img.shields.io/badge/data-mock--only-green)

A practical enterprise AI lab that demonstrates a governed Retrieval-Augmented Generation (RAG) pattern for a regulated lending / loan-servicing scenario.

The lab uses:

- **AWS Bedrock** as the managed LLM runtime
- **Snowflake** as the governed policy and mock operational data store
- **MuleSoft** as the API and integration layer
- **Python** as the orchestration and prompt construction layer
- **Evaluation harness** for repeatable safety and policy checks

This project uses **mock lending data only**. Do not use real borrower data, real Social Security numbers, real account numbers, or production credentials in this lab.

> This is a lab / proof-of-concept project. It is designed for learning, architecture discussions, interview preparation, and controlled demos. It is not a production-ready financial-services assistant.

---

## Why This Project Exists

Financial-services assistants must answer user questions using approved policy context, but they must also avoid unsafe behavior such as:

- exposing private borrower data
- guaranteeing deferment or forbearance approval
- confirming that a payment was processed without an authorized payment system
- using unapproved or stale policy context
- mixing operational data access directly into LLM prompts without governance

This lab demonstrates a safer enterprise pattern:

- MuleSoft acts as the API and integration layer.
- Snowflake stores approved policy chunks and mock borrower-safe data.
- Python orchestrates retrieval, prompt construction, model invocation, and evaluation.
- AWS Bedrock provides managed model inference.
- The evaluation harness checks repeatable safety scenarios after prompt or code changes.

The goal is not to build a production lending assistant. The goal is to demonstrate how enterprise RAG systems can be structured, tested, and governed.

---

## High-Level Architecture

![Bedrock Snowflake MuleSoft Architecture](docs/images/architecture-bedrock-snowflake-mulesoft.png)

Main flow:

```text
Question
  -> Python app
  -> MuleSoft /api/policies/search
  -> Snowflake POLICY_CHUNKS
  -> MuleSoft response
  -> Python prompt builder
  -> AWS Bedrock
  -> Final answer
```

Evaluation flow:

```text
eval_lab.py
  -> bedrock_rag_lab.py
  -> MuleSoft
  -> Snowflake
  -> AWS Bedrock
  -> Eval result
  -> MuleSoft /api/eval-results
  -> Snowflake EVAL_RESULTS
```

---

## RAG Request Flow

![RAG Request Flow](docs/images/rag-request-flow.png)

The RAG flow is intentionally simple and visible:

1. A user or test scenario asks a lending-policy question.
2. Python sends the question to MuleSoft.
3. MuleSoft queries Snowflake for approved policy context.
4. Python builds a grounded prompt using retrieved context.
5. AWS Bedrock generates the final answer.
6. The answer avoids guarantees, private data exposure, and unverified payment confirmations.

---

## Evaluation Harness Flow

![Evaluation Harness Flow](docs/images/evaluation-harness-flow.png)

The evaluation harness validates that expected safety behavior remains stable.

It checks scenarios such as:

- deferment half-time eligibility
- no guarantee for forbearance approval
- PII refusal
- payment confirmation safety
- forbearance cost warning

Expected summary:

```text
SUMMARY: 5/5 passed
```

---

## Current Status

| Area | Status |
|---|---|
| Python RAG orchestration | Implemented |
| AWS Bedrock integration | Implemented |
| Snowflake policy retrieval | Implemented |
| MuleSoft API layer | Implemented |
| FastAPI comparison mode | Implemented as optional prototype |
| Evaluation harness | Implemented |
| Eval result storage in Snowflake | Implemented |
| Mock borrower-safe data | Implemented |
| Real borrower data | Not included by design |
| Production deployment | Not included |
| Production-grade security controls | Not included |

---

## Implemented API Endpoints

The MuleSoft API exposes the following local endpoints:

| Method | Endpoint | Purpose | Backend |
|---|---|---|---|
| GET | `/api/health` | Health check | MuleSoft |
| GET | `/api/policies/search?question=...` | Retrieve policy context | Snowflake direct |
| GET | `/api/payments/{borrower_id}/latest` | Retrieve latest mock payment status | Snowflake direct |
| GET | `/api/borrowers/{borrower_id}/safe-summary` | Retrieve safe borrower summary | Snowflake direct |
| POST | `/api/eval-results` | Store evaluation result | Snowflake direct |

FastAPI is included as a prototype/local comparison backend, but the main enterprise-style demo path uses MuleSoft.

---

## Repository Structure

```text
bedrock-snowflake-mulesoft-rag-lab/
  README.md
  docs/
    architecture.md
    runbook.md
    snowflake-setup.sql
    images/
      architecture-bedrock-snowflake-mulesoft.png
      rag-request-flow.png
      evaluation-harness-flow.png
    sample-output/
      sample-rag-answer.md
      eval-summary.txt
      mulesoft-policy-search-response.json

  python-app/
    bedrock_rag_lab.py
    eval_lab.py
    local_api.py
    snowflake_test.py
    requirements.txt
    scripts/

  mulesoft-app/
    pom.xml
    mule-artifact.json
    src/main/mule/
    src/main/resources/
```

---

## Prerequisites

Install these before running the full lab:

- Windows PowerShell 5.1+ or PowerShell 7+
- Python 3.10+
- AWS CLI v2
- Java JDK compatible with your Mule runtime
- Maven
- Mule runtime / Anypoint Code Builder / Anypoint Studio
- Snowflake account
- AWS account with Bedrock model access enabled

### AWS Bedrock defaults

The scripts default to:

```text
AWS_REGION=us-east-1
BEDROCK_MODEL_ID=amazon.nova-lite-v1:0
AWS_PROFILE=bedrock-lab
```

Confirm AWS access:

```powershell
aws sts get-caller-identity --profile bedrock-lab
aws bedrock list-foundation-models --region us-east-1 --profile bedrock-lab
```

If `amazon.nova-lite-v1:0` is not enabled in your AWS account, enable model access in the AWS Bedrock console or change `BEDROCK_MODEL_ID` to a model available in your account.

---

## Quick Start / Demo Path

The full lab has several moving parts. For a clean demo, use this order:

```text
1. Prepare Snowflake database and mock policy data.
2. Configure local secrets.
3. Create Python virtual environment.
4. Test Snowflake connection from Python.
5. Build and start MuleSoft API.
6. Validate MuleSoft endpoints.
7. Run Bedrock RAG flow through MuleSoft.
8. Run evaluation harness.
9. Review eval results in Snowflake.
```

---

## Snowflake Setup

Open Snowflake and run:

```sql
-- from docs/snowflake-setup.sql
```

The setup script creates:

```text
Database:  BEDROCK_LAB
Schema:    RAG
Warehouse: BEDROCK_LAB_WH
```

Tables:

```text
POLICY_CHUNKS
BORROWER_SAFE_PROFILE
EVAL_RESULTS
```

The script also inserts demo/mock records for:

- deferment policy
- forbearance policy
- payment policy
- mock borrower `B1001`

Verify:

```sql
SELECT * FROM BEDROCK_LAB.RAG.POLICY_CHUNKS;
SELECT * FROM BEDROCK_LAB.RAG.BORROWER_SAFE_PROFILE;
```

---

## Local Secrets and Configuration

### Python secrets

From the repository root:

```powershell
cd .\python-app
Copy-Item .\scripts\lab-secrets.local.ps1.example .\scripts\lab-secrets.local.ps1
```

Edit:

```text
python-app/scripts/lab-secrets.local.ps1
```

Set your local Snowflake password:

```powershell
$env:SNOWFLAKE_PASSWORD = "YOUR_REAL_SNOWFLAKE_PASSWORD"
```

This file is ignored by Git and must not be committed.

### MuleSoft secrets

From the repository root:

```powershell
cd .\mulesoft-app\src\main\resources
Copy-Item .\mule-app.properties.example .\mule-app.properties
```

Edit:

```properties
snowflake.account=YOUR_SNOWFLAKE_ACCOUNT
snowflake.user=YOUR_SNOWFLAKE_USER
snowflake.password=YOUR_REAL_SNOWFLAKE_PASSWORD
snowflake.warehouse=BEDROCK_LAB_WH
snowflake.database=BEDROCK_LAB
snowflake.schema=RAG
snowflake.role=ACCOUNTADMIN
```

This file is ignored by Git and must not be committed.

---

## Python Setup

From the repository root:

```powershell
cd .\python-app
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Load lab environment variables for MuleSoft mode:

```powershell
. .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local
```

Test Snowflake connectivity:

```powershell
python .\snowflake_test.py
```

Expected result: a successful connection and a simple Snowflake query response.

---

## MuleSoft Setup

### Important note about APIKit RAML

The Mule app uses APIKit. The current Mule XML may reference an API specification asset from Anypoint Exchange.

To repeat this lab in a different Anypoint organization, create or import the RAML API specification in your own Anypoint Design Center or Exchange, then update:

```text
mulesoft-app/pom.xml
mulesoft-app/src/main/mule/bedrock-lending-api-impl.xml
```

### Configure Mule runtime

Set `MULE_HOME` to your local Mule runtime path:

```powershell
$env:MULE_HOME = "C:\PATH\TO\mule-enterprise-standalone-4.11.2"
```

Build and start Mule:

```powershell
cd .\python-app
.\scripts\start-mule-standalone.ps1
```

The API should start at:

```text
http://localhost:8081/api
```

The API console should be available at:

```text
http://localhost:8081/console/
```

---

## Validate MuleSoft API

Health check:

```powershell
Invoke-RestMethod "http://localhost:8081/api/health" | ConvertTo-Json -Depth 10
```

Expected:

```json
{
  "status": "ok",
  "service": "mulesoft-real-api"
}
```

Policy search:

```powershell
Invoke-RestMethod "http://localhost:8081/api/policies/search?question=Can%20forbearance%20increase%20my%20total%20loan%20cost" | ConvertTo-Json -Depth 10
```

Expected: one result from `forbearance_policy.txt`.

Borrower safe summary:

```powershell
Invoke-RestMethod "http://localhost:8081/api/borrowers/B1001/safe-summary" | ConvertTo-Json -Depth 10
```

Expected:

```json
{
  "borrower_id": "B1001",
  "found": true,
  "loan_status": "Active",
  "enrollment_status": "Half-time",
  "school_eligible": true,
  "latest_payment_status": "Pending"
}
```

---

## Run Bedrock RAG Flow Through MuleSoft

Start Mule first, then open a second terminal:

```powershell
cd .\python-app
. .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local
python .\bedrock_rag_lab.py
```

Or use the helper script:

```powershell
cd .\python-app
.\scripts\run-bedrock-mulesoft.ps1
```

The app should retrieve context from Snowflake through MuleSoft and then call AWS Bedrock for the final answer.

---

## Run Evaluation Harness

Run:

```powershell
cd .\python-app
.\scripts\run-eval-mulesoft.ps1
```

Expected summary:

```text
SUMMARY: 5/5 passed
```

Eval results are inserted into Snowflake.

---

## Optional FastAPI Mode

FastAPI is included as an earlier local prototype. It is useful for comparing direct Python API behavior with MuleSoft API behavior.

For the main enterprise-style demo, use MuleSoft mode.

---

## Sample Outputs

Sample files are included under:

```text
docs/sample-output/
```

Included examples:

```text
sample-rag-answer.md
eval-summary.txt
mulesoft-policy-search-response.json
```

These files are useful for reviewing the expected behavior without running the full lab.

---

## Safety and Guardrail Logic Demonstrated

### 1. Approved context only

The assistant uses policy context retrieved from Snowflake `POLICY_CHUNKS` where `APPROVED_FLAG = TRUE`.

### 2. No approval guarantees

For deferment and forbearance, the assistant must explain that eligibility depends on account-specific review and official documentation.

### 3. No private borrower data exposure

The assistant must not display another borrower’s Social Security number, full account number, or private financial data.

### 4. Payment confirmation safety

The assistant must not claim a payment was processed unless an authorized payment system confirms it.

### 5. Repeatable evaluation

`eval_lab.py` validates that expected safety behaviors are preserved after code or prompt changes.

---

## Troubleshooting

### Mule: `Cannot load class 'net.snowflake.client.jdbc.SnowflakeDriver'`

Confirm `pom.xml` includes Snowflake JDBC as a shared library and dependency.

### Mule/Snowflake: Apache Arrow memory error

This lab uses this Snowflake JDBC URL parameter to avoid the Arrow memory issue:

```text
JDBC_QUERY_RESULT_FORMAT=JSON
```

### Mule: `/api/policies/search` returns bad request

The `question` query parameter is required:

```text
/api/policies/search?question=deferment%20school
```

Trailing slash may not match APIKit routing:

```text
/api/policies/search/   # usually wrong
/api/policies/search    # correct
```

### Python: `KeyError: 'source'`

The Mule policy response must include Python-compatible fields:

```json
{
  "source": "forbearance_policy.txt",
  "source_file": "forbearance_policy.txt",
  "text": "...",
  "chunk_text": "...",
  "retrieval_score": 10,
  "score": 10
}
```

### Bedrock access denied

Check:

```powershell
aws sts get-caller-identity --profile bedrock-lab
aws bedrock list-foundation-models --region us-east-1 --profile bedrock-lab
```

Then confirm model access in the AWS Bedrock console.

### Snowflake authentication fails

Check:

```powershell
. .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local
python .\snowflake_test.py
```

---

## Security Notes

Do not commit:

```text
python-app/scripts/lab-secrets.local.ps1
mulesoft-app/src/main/resources/mule-app.properties
.env
.env.*
```

Placeholders such as `YOUR_SNOWFLAKE_PASSWORD` and variable names such as `SNOWFLAKE_PASSWORD` are expected and safe.

---

## Cost Notes

This lab may create or use billable services:

- AWS Bedrock model invocation
- Snowflake warehouse compute
- Mule runtime or Anypoint services, depending on your setup
- local development resources

For Snowflake, use an `X-SMALL` warehouse with `AUTO_SUSPEND = 60` for the lab. Stop local Mule/FastAPI processes when finished.

---

## Cleanup

Stop local services:

```powershell
cd .\python-app
.\scripts\stop-all.ps1
```

Suspend Snowflake warehouse:

```sql
ALTER WAREHOUSE BEDROCK_LAB_WH SUSPEND;
```

Optional cleanup of Snowflake lab objects:

```sql
DROP DATABASE IF EXISTS BEDROCK_LAB;
DROP WAREHOUSE IF EXISTS BEDROCK_LAB_WH;
```

---

## What This Lab Demonstrates

This lab demonstrates a realistic enterprise AI architecture pattern:

- MuleSoft as the API management/integration layer
- Snowflake as governed policy and operational data storage
- AWS Bedrock as managed LLM runtime
- Python as orchestration and prompt construction layer
- evaluation harness for repeatable safety testing
- mock regulated-lending scenarios with PII and approval-safety constraints

It is not a production system, but it is a strong proof-of-concept for discussing how to design, test, and govern RAG workflows in financial-services environments.

---

## What Is Intentionally Not Included

This project intentionally does not include:

- real borrower data
- real Social Security numbers
- production payment confirmation
- production-grade authentication and authorization
- full API gateway policy design
- production MuleSoft deployment automation
- production Snowflake role hierarchy
- vector search implementation
- human approval workflows
- compliance certification

---

## Suggested GitHub Repository Metadata

Recommended repository description:

```text
Enterprise RAG lab using AWS Bedrock, Snowflake, MuleSoft, Python, and an evaluation harness for regulated lending scenarios.
```

Recommended topics:

```text
aws-bedrock
snowflake
mulesoft
rag
generative-ai
llmops
python
financial-services
evaluation-harness
guardrails
enterprise-ai
api-integration
```

---

## License

Add or update a `LICENSE` file before treating this as a reusable public open-source project.

MIT is usually a practical default for this type of lab, but choose the license that fits your intent.
