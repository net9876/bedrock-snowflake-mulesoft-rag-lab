# scripts\stop-mulesoft.ps1
# Stops processes listening on Mule local port 8081.

$Port = 8081

Write-Host "Stopping MuleSoft local processes on port $Port..." -ForegroundColor Cyan

$Connections = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue

if (-not $Connections) {
    Write-Host "No process found on port $Port." -ForegroundColor Yellow
    return
}

$Pids = $Connections | Select-Object -ExpandProperty OwningProcess -Unique

foreach ($PidValue in $Pids) {
    try {
        $Process = Get-Process -Id $PidValue -ErrorAction Stop
        Write-Host "Stopping PID $PidValue ($($Process.ProcessName))"
        Stop-Process -Id $PidValue -Force
    } catch {
        Write-Host "Could not stop PID $PidValue: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}



