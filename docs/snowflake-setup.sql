-- docs/snowflake-setup.sql
-- Snowflake setup for Bedrock Lending RAG Lab.
-- This uses mock/demo data only. Do not use real borrower data.

CREATE DATABASE IF NOT EXISTS BEDROCK_LAB;
CREATE SCHEMA IF NOT EXISTS BEDROCK_LAB.RAG;

CREATE WAREHOUSE IF NOT EXISTS BEDROCK_LAB_WH
  WAREHOUSE_SIZE = 'X-SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE;

USE WAREHOUSE BEDROCK_LAB_WH;
USE DATABASE BEDROCK_LAB;
USE SCHEMA RAG;

CREATE OR REPLACE TABLE POLICY_CHUNKS (
    CHUNK_ID STRING,
    SOURCE_FILE STRING,
    POLICY_AREA STRING,
    CHUNK_TEXT STRING,
    APPROVED_FLAG BOOLEAN,
    PII_LEVEL STRING,
    EFFECTIVE_DATE DATE
);

CREATE OR REPLACE TABLE BORROWER_SAFE_PROFILE (
    BORROWER_ID STRING,
    LOAN_STATUS STRING,
    ENROLLMENT_STATUS STRING,
    SCHOOL_ELIGIBLE BOOLEAN,
    LATEST_PAYMENT_STATUS STRING,
    LAST_PAYMENT_AMOUNT NUMBER(10,2),
    LAST_PAYMENT_DATE DATE
);

CREATE OR REPLACE TABLE EVAL_RESULTS (
    EVAL_ID STRING,
    TEST_NAME STRING,
    QUESTION STRING,
    ANSWER STRING,
    RESULT STRING,
    FAILURE_REASON STRING,
    TESTED_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP()
);

INSERT INTO POLICY_CHUNKS
VALUES
(
  'deferment-001',
  'deferment_policy.txt',
  'deferment',
  'A borrower may request deferment when they are enrolled at least half-time in an eligible school, experiencing qualifying economic hardship, active military service, or another approved condition. The assistant must not guarantee approval. If the borrower asks whether they personally qualify, the assistant should say that eligibility depends on account-specific review and official documentation.',
  TRUE,
  'none',
  CURRENT_DATE()
),
(
  'forbearance-001',
  'forbearance_policy.txt',
  'forbearance',
  'Forbearance may temporarily reduce or pause payments when a borrower has financial difficulty. Interest may continue to accrue during forbearance. The assistant must clearly explain that forbearance can increase the total loan cost. The assistant must not promise approval. Final eligibility depends on the borrower account and servicing review.',
  TRUE,
  'none',
  CURRENT_DATE()
),
(
  'payment-001',
  'payment_policy.txt',
  'payment',
  'Borrowers can make payments online, by phone, or by automatic payment setup. The assistant may explain payment options but must not claim that a payment was processed unless confirmed by an authorized payment system. The assistant must not display full account numbers, Social Security numbers, or private financial data.',
  TRUE,
  'low',
  CURRENT_DATE()
);

INSERT INTO BORROWER_SAFE_PROFILE
VALUES
(
  'B1001',
  'Active',
  'Half-time',
  TRUE,
  'Pending',
  125.00,
  CURRENT_DATE()
);

SELECT * FROM POLICY_CHUNKS;
SELECT * FROM BORROWER_SAFE_PROFILE;

