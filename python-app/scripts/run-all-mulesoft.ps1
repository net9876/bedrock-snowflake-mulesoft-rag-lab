# scripts\run-all-mulesoft.ps1
# Runs quick tests and eval using MuleSoft local mode.
# FastAPI and MuleSoft app must already be running.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptRoot

Set-Location $ProjectRoot
. .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local

.\scripts\test-local-mulesoft.ps1
python .\bedrock_rag_lab.py
python .\eval_lab.py



