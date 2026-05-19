# scripts\set-lab-env.ps1
# Loads environment variables for the Bedrock + Snowflake + FastAPI + MuleSoft lab.
# Dot-source this script:
# . .\scripts\set-lab-env.ps1
#
# API modes:
# . .\scripts\set-lab-env.ps1 -ApiMode fastapi
# . .\scripts\set-lab-env.ps1 -ApiMode mulesoft-local
# . .\scripts\set-lab-env.ps1 -ApiMode mulesoft-mock

param(
    [ValidateSet("fastapi", "mulesoft-local", "mulesoft-mock")]
    [string]$ApiMode = "fastapi",

    [string]$MuleSoftMockUrl = "https://anypoint.mulesoft.com/mocking/api/v1/links/789f288d-c377-4851-8e11-05b92725d684"
)

Write-Host "Setting Bedrock Lending Lab environment variables..." -ForegroundColor Cyan

$env:BEDROCK_LAB_PROJECT_PATH = "C:\projects\bedrock-lending-rag-lab-publish\python-app"
$env:MULESOFT_PROJECT_PATH = "C:\projects\bedrock-lending-rag-lab-publish\mulesoft-app"

if (-not (Test-Path $env:BEDROCK_LAB_PROJECT_PATH)) {
    Write-Host "Project path not found: $env:BEDROCK_LAB_PROJECT_PATH" -ForegroundColor Red
    exit 1
}

Set-Location $env:BEDROCK_LAB_PROJECT_PATH

$VenvActivate = Join-Path $env:BEDROCK_LAB_PROJECT_PATH ".venv\Scripts\Activate.ps1"

if (Test-Path $VenvActivate) {
    & $VenvActivate
} else {
    Write-Host "Python virtual environment not found: $VenvActivate" -ForegroundColor Red
    exit 1
}

# AWS / Bedrock
$env:AWS_PROFILE = "bedrock-lab"
$env:AWS_REGION = "us-east-1"
$env:BEDROCK_MODEL_ID = "amazon.nova-lite-v1:0"

# Snowflake
$env:SNOWFLAKE_USER = "YOUR_SNOWFLAKE_USER"
$env:SNOWFLAKE_ACCOUNT = "YOUR_SNOWFLAKE_ACCOUNT"
$env:SNOWFLAKE_WAREHOUSE = "BEDROCK_LAB_WH"
$env:SNOWFLAKE_DATABASE = "BEDROCK_LAB"
$env:SNOWFLAKE_SCHEMA = "RAG"
$env:SNOWFLAKE_ROLE = "ACCOUNTADMIN"

# Load local secrets if present.
$SecretsFile = Join-Path $env:BEDROCK_LAB_PROJECT_PATH "scripts\lab-secrets.local.ps1"

if (Test-Path $SecretsFile) {
    . $SecretsFile
} elseif (-not $env:SNOWFLAKE_PASSWORD) {
    $SnowflakePassword = Read-Host "Enter Snowflake password" -AsSecureString
    $env:SNOWFLAKE_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($SnowflakePassword)
    )
}

# API mode
$env:API_MODE = $ApiMode

switch ($ApiMode) {
    "fastapi" {
        $env:LOCAL_API_BASE_URL = "http://127.0.0.1:8000"
    }
    "mulesoft-local" {
        $env:LOCAL_API_BASE_URL = "http://localhost:8081/api"
    }
    "mulesoft-mock" {
        $env:LOCAL_API_BASE_URL = $MuleSoftMockUrl
    }
}

# ngrok
$env:NGROK_BACKEND_PORT = "8000"

Write-Host ""
Write-Host "Environment loaded." -ForegroundColor Green
Write-Host "BEDROCK_LAB_PROJECT_PATH: $env:BEDROCK_LAB_PROJECT_PATH"
Write-Host "MULESOFT_PROJECT_PATH:    $env:MULESOFT_PROJECT_PATH"
Write-Host "AWS_PROFILE:              $env:AWS_PROFILE"
Write-Host "AWS_REGION:               $env:AWS_REGION"
Write-Host "BEDROCK_MODEL_ID:         $env:BEDROCK_MODEL_ID"
Write-Host "SNOWFLAKE_ACCOUNT:        $env:SNOWFLAKE_ACCOUNT"
Write-Host "SNOWFLAKE_WAREHOUSE:      $env:SNOWFLAKE_WAREHOUSE"
Write-Host "SNOWFLAKE_DATABASE:       $env:SNOWFLAKE_DATABASE"
Write-Host "SNOWFLAKE_SCHEMA:         $env:SNOWFLAKE_SCHEMA"
Write-Host "API_MODE:                 $env:API_MODE"
Write-Host "LOCAL_API_BASE_URL:       $env:LOCAL_API_BASE_URL"
Write-Host ""

Write-Host "Recommended tests:" -ForegroundColor Yellow
Write-Host "  aws sts get-caller-identity"
Write-Host "  python .\snowflake_test.py"
Write-Host ""



