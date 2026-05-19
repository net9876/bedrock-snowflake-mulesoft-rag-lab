# scripts\build-mulesoft.ps1
# Builds MuleSoft app.

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. "$ScriptRoot\set-lab-env.ps1" -ApiMode mulesoft-local

if (-not (Test-Path $env:MULESOFT_PROJECT_PATH)) {
    Write-Host "MuleSoft project path not found: $env:MULESOFT_PROJECT_PATH" -ForegroundColor Red
    exit 1
}

Set-Location $env:MULESOFT_PROJECT_PATH

Write-Host "Building MuleSoft app..." -ForegroundColor Cyan
mvn clean package -DskipMunitTests

if ($LASTEXITCODE -ne 0) {
    Write-Host "MuleSoft build failed." -ForegroundColor Red
    exit $LASTEXITCODE
}

Write-Host ""
Write-Host "Build completed." -ForegroundColor Green
Write-Host "Start Mule app from VSCode / Anypoint Code Builder:" -ForegroundColor Yellow
Write-Host "  Open project: $env:MULESOFT_PROJECT_PATH"
Write-Host "  Run: MuleSoft: Run Mule Application"
Write-Host ""
Write-Host "Expected local URL:"
Write-Host "  http://localhost:8081/api/health"



