# Runbook

Detailed run instructions will be added later.

High-level flow:

- Python app calls MuleSoft local API.
- MuleSoft queries Snowflake directly.
- Python app builds final prompt and calls AWS Bedrock.
- Eval results are written back through MuleSoft into Snowflake.

