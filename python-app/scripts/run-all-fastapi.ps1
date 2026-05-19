# scripts\run-all-fastapi.ps1
# Runs quick tests and eval using FastAPI mode.
# FastAPI must already be running.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptRoot

Set-Location $ProjectRoot
. .\scripts\set-lab-env.ps1 -ApiMode fastapi

.\scripts\test-local-fastapi.ps1
python .\bedrock_rag_lab.py
python .\eval_lab.py



