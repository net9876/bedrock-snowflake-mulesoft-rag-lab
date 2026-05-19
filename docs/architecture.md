# Architecture

Detailed architecture documentation will be added later.

Current main flow:

bedrock_rag_lab.py / eval_lab.py
  -> MuleSoft local API
  -> Snowflake
  -> MuleSoft local API
  -> Python prompt builder
  -> AWS Bedrock

