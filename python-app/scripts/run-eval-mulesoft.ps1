# scripts\run-eval-mulesoft.ps1
# Runs eval harness through local MuleSoft API implementation.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectRoot = Split-Path -Parent $ScriptRoot

Set-Location $ProjectRoot
. .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local

Write-Host "Running eval through MuleSoft local API: $env:LOCAL_API_BASE_URL" -ForegroundColor Cyan

python .\eval_lab.py



