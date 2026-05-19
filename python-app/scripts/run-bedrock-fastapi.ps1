# scripts\run-bedrock-fastapi.ps1
# Runs Bedrock lab through FastAPI directly.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptRoot

Set-Location $ProjectRoot
. .\scripts\set-lab-env.ps1 -ApiMode fastapi

Write-Host "Running Bedrock lab through FastAPI: $env:LOCAL_API_BASE_URL" -ForegroundColor Cyan

python .\bedrock_rag_lab.py



