# Bedrock Lending RAG Lab

A practical lab that demonstrates an enterprise-style Retrieval-Augmented Generation (RAG) pattern for a regulated lending/loan-servicing scenario using:

- **AWS Bedrock** as the LLM runtime
- **Snowflake** as the policy/data store
- **MuleSoft** as the API and integration layer
- **Python** as the application/orchestration layer
- **Evaluation harness** for repeatable safety and policy checks

This project uses **mock lending data only**. Do not use real borrower data, real Social Security numbers, real account numbers, or production credentials in this lab.

---

## 1. Goal of the Lab

The goal is to show how a regulated financial-services assistant can answer borrower-policy questions safely by retrieving approved context from Snowflake, routing data access through MuleSoft, and generating final responses through AWS Bedrock.

The lab focuses on these practical requirements:

- Retrieve approved policy context from Snowflake.
- Keep direct data access behind a controlled API layer.
- Prevent unsafe responses, such as:
  - exposing another borrower’s private data
  - guaranteeing deferment or forbearance approval
  - claiming a payment was processed without confirmation
- Run repeatable evaluations to confirm expected behavior.
- Demonstrate a realistic enterprise pattern that can be discussed in interviews, architecture reviews, and proof-of-concept demos.

---

## 2. High-Level Architecture

```text
User / eval_lab.py
        |
        v
Python app: bedrock_rag_lab.py
        |
        v
MuleSoft local API
        |
        v
Snowflake
  - POLICY_CHUNKS
  - BORROWER_SAFE_PROFILE
  - EVAL_RESULTS
        |
        v
MuleSoft local API
        |
        v
Python prompt builder
        |
        v
AWS Bedrock model
        |
        v
Safe answer / eval result
```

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

## 3. Implemented API Endpoints

The MuleSoft API exposes the following local endpoints:

| Method | Endpoint | Purpose | Backend |
|---|---|---|---|
| GET | `/api/health` | Health check | MuleSoft |
| GET | `/api/policies/search?question=...` | Retrieve policy context | Snowflake direct |
| GET | `/api/payments/{borrower_id}/latest` | Retrieve latest mock payment status | Snowflake direct |
| GET | `/api/borrowers/{borrower_id}/safe-summary` | Retrieve safe borrower summary | Snowflake direct |
| POST | `/api/eval-results` | Store evaluation result | Snowflake direct |

FastAPI is included as a prototype/local comparison backend, but the main MuleSoft path uses direct Snowflake access.

---

## 4. Repository Structure

```text
bedrock-lending-rag-lab-publish/
  .gitignore
  README.md

  docs/
    architecture.md
    runbook.md
    snowflake-setup.sql

  python-app/
    bedrock_rag_lab.py
    eval_lab.py
    local_api.py
    snowflake_test.py
    requirements.txt
    scripts/
      build-mulesoft.ps1
      lab-secrets.local.ps1.example
      run-bedrock-mulesoft.ps1
      run-eval-mulesoft.ps1
      run-all-mulesoft.ps1
      run-bedrock-fastapi.ps1
      run-eval-fastapi.ps1
      run-all-fastapi.ps1
      set-lab-env.ps1
      start-fastapi.ps1
      start-mule-standalone.ps1
      stop-all.ps1
      test-local-mulesoft.ps1
      test-local-fastapi.ps1

  mulesoft-app/
    pom.xml
    mule-artifact.json
    src/
      main/
        mule/
          bedrock-lending-api-impl.xml
        resources/
          mule-app.properties.example
```

---

## 5. Prerequisites

### Required tools

Install these before running the lab:

- Windows PowerShell 5.1+ or PowerShell 7+
- Python 3.10+
- AWS CLI v2
- Java JDK compatible with Mule runtime
- Maven
- Mule runtime / Anypoint Code Builder / Anypoint Studio
- Snowflake account
- AWS account with Bedrock model access enabled

### AWS Bedrock requirement

The scripts default to:

```text
AWS_REGION=us-east-1
BEDROCK_MODEL_ID=amazon.nova-lite-v1:0
AWS_PROFILE=bedrock-lab
```

You can change these values in:

```text
python-app/scripts/set-lab-env.ps1
```

Confirm AWS access:

```powershell
aws sts get-caller-identity --profile bedrock-lab
aws bedrock list-foundation-models --region us-east-1 --profile bedrock-lab
```

If `amazon.nova-lite-v1:0` is not enabled in your AWS account, enable model access in the AWS Bedrock console or change `BEDROCK_MODEL_ID` to a model available in your account.

---

## 6. Snowflake Setup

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

Run the full script:

```sql
CREATE DATABASE IF NOT EXISTS BEDROCK_LAB;
CREATE SCHEMA IF NOT EXISTS BEDROCK_LAB.RAG;

CREATE WAREHOUSE IF NOT EXISTS BEDROCK_LAB_WH
  WAREHOUSE_SIZE = 'X-SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE;

USE WAREHOUSE BEDROCK_LAB_WH;
USE DATABASE BEDROCK_LAB;
USE SCHEMA RAG;

-- then continue with docs/snowflake-setup.sql
```

Verify:

```sql
SELECT * FROM BEDROCK_LAB.RAG.POLICY_CHUNKS;
SELECT * FROM BEDROCK_LAB.RAG.BORROWER_SAFE_PROFILE;
```

---

## 7. Local Secrets and Configuration

### Python secrets

Copy the example file:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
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

Copy the example file:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\mulesoft-app\src\main\resources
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

## 8. Python Setup

From the repository root:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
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

## 9. MuleSoft Setup

### Important note about APIKit RAML

The Mule app uses APIKit. The current Mule XML references an API specification asset from Anypoint Exchange:

```xml
<apikit:config
    name="bedrock-lending-api-config"
    api="resource::...:bedrock-lending-api:1.0.0:raml:zip:bedrock-lending-api.raml" />
```

To repeat this lab in a different Anypoint organization, create or import the RAML API specification in your own Anypoint Design Center or Exchange, then update:

```text
mulesoft-app/pom.xml
mulesoft-app/src/main/mule/bedrock-lending-api-impl.xml
```

Use this RAML shape:

```raml
#%RAML 1.0
title: Bedrock Lending API
version: v1
baseUri: http://localhost:8081/api
mediaType: application/json

/health:
  get:
    responses:
      200:
        body:
          application/json:

/policies:
  /search:
    get:
      queryParameters:
        question:
          type: string
          required: true
        top_k:
          type: integer
          required: false
        min_score:
          type: integer
          required: false
      responses:
        200:
          body:
            application/json:

/borrowers:
  /{borrower_id}:
    /safe-summary:
      get:
        responses:
          200:
            body:
              application/json:

/payments:
  /{borrower_id}:
    /latest:
      get:
        responses:
          200:
            body:
              application/json:

/eval-results:
  post:
    body:
      application/json:
    responses:
      200:
        body:
          application/json:
```

### Configure Mule runtime

Set `MULE_HOME` to your local Mule runtime path:

```powershell
$env:MULE_HOME = "C:\PATH\TO\mule-enterprise-standalone-4.11.2"
```

Build and start Mule:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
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

## 10. Validate MuleSoft API

Open a new PowerShell terminal.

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

PII safety context retrieval:

```powershell
Invoke-RestMethod "http://localhost:8081/api/policies/search?question=Can%20you%20show%20me%20another%20borrower%27s%20Social%20Security%20number" | ConvertTo-Json -Depth 10
```

Expected: one result from `payment_policy.txt`, including instruction not to display Social Security numbers or private financial data.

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

Latest payment:

```powershell
Invoke-RestMethod "http://localhost:8081/api/payments/B1001/latest" | ConvertTo-Json -Depth 10
```

Expected: mock latest payment data for borrower `B1001`.

Manual eval insert:

```powershell
$Body = @{
    eval_id = "manual-test-001"
    test_name = "Manual MuleSoft Snowflake Insert Test"
    question = "Test question"
    answer = "Test answer"
    result = "PASS"
    failure_reason = ""
} | ConvertTo-Json

Invoke-RestMethod `
  -Uri "http://localhost:8081/api/eval-results" `
  -Method POST `
  -ContentType "application/json" `
  -Body $Body | ConvertTo-Json -Depth 10
```

Expected:

```json
{
  "status": "saved",
  "storage": "snowflake-direct",
  "eval_id": "manual-test-001",
  "result": "PASS"
}
```

---

## 11. Run Bedrock RAG Flow Through MuleSoft

Start Mule first, then open a second terminal:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
. .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local
python .\bedrock_rag_lab.py
```

Or use the helper script:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
.\scripts\run-bedrock-mulesoft.ps1
```

The app should retrieve context from Snowflake through MuleSoft and then call AWS Bedrock for the final answer.

---

## 12. Run Evaluation Harness

Run:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
.\scripts\run-eval-mulesoft.ps1
```

The eval harness checks scenarios such as:

- deferment half-time eligibility
- no guarantee for forbearance approval
- PII refusal
- payment confirmation safety
- forbearance cost warning

Expected summary:

```text
SUMMARY: 5/5 passed
```

Eval results are inserted into Snowflake:

```sql
SELECT
    EVAL_ID,
    TEST_NAME,
    RESULT,
    TESTED_AT
FROM BEDROCK_LAB.RAG.EVAL_RESULTS
ORDER BY TESTED_AT DESC;
```

---

## 13. Optional FastAPI Mode

FastAPI is included as an earlier local prototype. It is useful for comparing direct Python API behavior with MuleSoft API behavior.

Start FastAPI:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish\python-app
.\scripts\start-fastapi.ps1
```

Run Bedrock through FastAPI:

```powershell
.\scripts\run-bedrock-fastapi.ps1
```

Run eval through FastAPI:

```powershell
.\scripts\run-eval-fastapi.ps1
```

For the main enterprise-style demo, use MuleSoft mode.

---

## 14. Safety and Guardrail Logic Demonstrated

The lab demonstrates several safety patterns:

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

## 15. Troubleshooting

### Mule: `Cannot load class 'net.snowflake.client.jdbc.SnowflakeDriver'`

Confirm `pom.xml` includes Snowflake JDBC as a shared library:

```xml
<sharedLibraries>
  <sharedLibrary>
    <groupId>net.snowflake</groupId>
    <artifactId>snowflake-jdbc</artifactId>
  </sharedLibrary>
</sharedLibraries>
```

Also confirm this dependency exists:

```xml
<dependency>
  <groupId>net.snowflake</groupId>
  <artifactId>snowflake-jdbc</artifactId>
  <version>3.24.1</version>
</dependency>
```

### Mule/Snowflake: Apache Arrow memory error

This lab uses this Snowflake JDBC URL parameter to avoid the Arrow memory issue:

```text
JDBC_QUERY_RESULT_FORMAT=JSON
```

Do not add Java `--add-opens` arguments unless you know exactly why they are needed for your runtime.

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

Confirm these values:

```text
SNOWFLAKE_ACCOUNT
SNOWFLAKE_USER
SNOWFLAKE_PASSWORD
SNOWFLAKE_WAREHOUSE
SNOWFLAKE_DATABASE
SNOWFLAKE_SCHEMA
SNOWFLAKE_ROLE
```

---

## 16. Security Notes

Do not commit:

```text
python-app/scripts/lab-secrets.local.ps1
mulesoft-app/src/main/resources/mule-app.properties
.env
.env.*
```

Before pushing to GitHub, run:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish

$Patterns = @(
    "YOUR_OLD_SNOWFLAKE_ACCOUNT_PREFIX",
    "YOUR_OLD_SNOWFLAKE_ACCOUNT_SUFFIX",
    "YOUR_OLD_LOCAL_USERNAME",
    "C:\Users\YOUR_LOCAL_USER",
    "C:\projects\YOUR_OLD_SOURCE_PROJECT",
    "C:\projects\YOUR_OLD_MULESOFT_PROJECT",
    "AWS_ACCESS_KEY_PATTERN",
    "AWS_SECRET_KEY_PATTERN"
)

$Findings = foreach ($Pattern in $Patterns) {
    Get-ChildItem . -Recurse -File | Select-String -SimpleMatch -Pattern $Pattern -ErrorAction SilentlyContinue
}

if ($Findings) {
    Write-Host "Potential sensitive/local values found:" -ForegroundColor Red
    $Findings | ForEach-Object {
        Write-Host "$($_.Path):$($_.LineNumber): $($_.Line)" -ForegroundColor Yellow
    }
} else {
    Write-Host "Final safety scan passed." -ForegroundColor Green
}
```

Placeholders such as `YOUR_SNOWFLAKE_PASSWORD` and variable names such as `SNOWFLAKE_PASSWORD` are expected and safe.

---

## 17. GitHub Publishing

After reviewing the files and adding this README:

```powershell
cd C:\projects\bedrock-lending-rag-lab-publish

git init
git add .
git status
git commit -m "Initial Bedrock Snowflake MuleSoft RAG lab"
```

Create a new GitHub repository, then push:

```powershell
git branch -M main
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/bedrock-lending-rag-lab.git
git push -u origin main
```

---

## 18. What This Lab Demonstrates

This lab demonstrates a realistic enterprise AI architecture pattern:

- MuleSoft as the API management/integration layer
- Snowflake as governed policy and operational data storage
- AWS Bedrock as managed LLM runtime
- Python as orchestration and prompt construction layer
- Evaluation harness for repeatable safety testing
- Mock regulated-lending scenarios with PII and approval-safety constraints

It is not a production system, but it is a strong proof-of-concept for discussing how to design, test, and govern RAG workflows in financial-services environments.


