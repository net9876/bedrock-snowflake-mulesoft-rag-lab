# scripts\run-eval-fastapi.ps1
# Runs eval harness through FastAPI directly.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptRoot

Set-Location $ProjectRoot
. .\scripts\set-lab-env.ps1 -ApiMode fastapi

Write-Host "Running eval through FastAPI: $env:LOCAL_API_BASE_URL" -ForegroundColor Cyan

python .\eval_lab.py



