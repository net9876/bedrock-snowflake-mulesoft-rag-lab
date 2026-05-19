# scripts\start-fastapi.ps1
# Starts FastAPI backend on port 8000 in the current console.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptRoot

Set-Location $ProjectRoot
. .\scripts\set-lab-env.ps1 -ApiMode fastapi

Write-Host "Starting FastAPI backend on http://127.0.0.1:8000 ..." -ForegroundColor Cyan

python -m uvicorn local_api:app --host 127.0.0.1 --port 8000



