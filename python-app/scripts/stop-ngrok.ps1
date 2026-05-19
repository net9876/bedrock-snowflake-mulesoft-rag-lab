# scripts\stop-ngrok.ps1

Write-Host "Stopping ngrok processes..." -ForegroundColor Cyan

$Processes = Get-Process -Name "ngrok" -ErrorAction SilentlyContinue

if (-not $Processes) {
    Write-Host "No ngrok process found." -ForegroundColor Yellow
    return
}

$Processes | ForEach-Object {
    Write-Host "Stopping PID $($_.Id) ($($_.ProcessName))"
    Stop-Process -Id $_.Id -Force
}



