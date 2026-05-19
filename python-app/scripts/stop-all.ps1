# scripts\stop-all.ps1
# Stops FastAPI, MuleSoft local listener, and ngrok.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "Stopping all local lab components..." -ForegroundColor Cyan

& "$ScriptRoot\stop-fastapi.ps1"
& "$ScriptRoot\stop-mulesoft.ps1"
& "$ScriptRoot\stop-ngrok.ps1"

Write-Host "Done." -ForegroundColor Green



