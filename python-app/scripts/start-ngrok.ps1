# scripts\start-ngrok.ps1
# Starts ngrok for local FastAPI backend on port 8000.
# Needed only when testing CloudHub -> local laptop access.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptRoot\set-lab-env.ps1" -ApiMode fastapi

Write-Host "Starting ngrok for FastAPI backend on port $env:NGROK_BACKEND_PORT..." -ForegroundColor Cyan
Write-Host "Keep this terminal open while testing CloudHub/ngrok mode." -ForegroundColor Yellow

ngrok http $env:NGROK_BACKEND_PORT



