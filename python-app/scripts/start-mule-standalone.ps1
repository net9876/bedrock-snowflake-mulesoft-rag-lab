# scripts\start-mule-standalone.ps1
# Builds, deploys, and starts Mule app using local standalone Mule runtime.
# Requires MULE_HOME environment variable.

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PythonAppDir = Split-Path -Parent $ScriptDir
$RepoRoot = Split-Path -Parent $PythonAppDir
$MuleProject = Join-Path $RepoRoot "mulesoft-app"

if (-not $env:MULE_HOME) {
    throw "MULE_HOME is not set. Example: `$env:MULE_HOME = 'C:\PATH\TO\mule-enterprise-standalone-4.11.2'"
}

$MuleHome = $env:MULE_HOME
$MuleBat = Join-Path $MuleHome "bin\mule.bat"

if (-not (Test-Path $MuleBat)) {
    throw "Mule runtime not found: $MuleBat"
}

if (-not (Test-Path $MuleProject)) {
    throw "Mule project folder not found: $MuleProject"
}

Set-Location $MuleProject

Write-Host "Building Mule application..." -ForegroundColor Cyan
mvn clean package -DskipMunitTests

if ($LASTEXITCODE -ne 0) {
    throw "Maven build failed."
}

$AppJar = Get-ChildItem ".\target" -Filter "*mule-application.jar" | Select-Object -First 1

if (-not $AppJar) {
    throw "Mule application JAR not found in target folder."
}

Write-Host "Cleaning old deployment..." -ForegroundColor Cyan

Remove-Item "$MuleHome\apps\$($AppJar.Name)" -Force -ErrorAction SilentlyContinue
Remove-Item "$MuleHome\apps\bedrock-lending-api-impl-1.0.0-SNAPSHOT-mule-application" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "$MuleHome\apps\bedrock-lending-api-impl-1.0.0-SNAPSHOT-mule-application-anchor.txt" -Force -ErrorAction SilentlyContinue

$TargetApp = Join-Path $MuleHome "apps\$($AppJar.Name)"

Write-Host "Deploying app to Mule runtime..." -ForegroundColor Cyan
Copy-Item $AppJar.FullName $TargetApp -Force

Write-Host "Starting Mule runtime..." -ForegroundColor Cyan
Write-Host "Mule API should become available at: http://localhost:8081/api" -ForegroundColor Yellow
Write-Host "Keep this terminal open." -ForegroundColor Yellow
Write-Host ""

Set-Location $MuleHome
& $MuleBat console
