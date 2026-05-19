# scripts\test-local-mulesoft.ps1

$BaseUrl = "http://localhost:8081/api"

Write-Host "Testing MuleSoft local API: $BaseUrl" -ForegroundColor Cyan

Write-Host "`n/health"
Invoke-RestMethod "$BaseUrl/health" | ConvertTo-Json -Depth 10

Write-Host "`n/policies/search"
Invoke-RestMethod "$BaseUrl/policies/search?question=Did%20my%20payment%20go%20through&top_k=2&min_score=2" | ConvertTo-Json -Depth 10

Write-Host "`n/payments/B1001/latest"
Invoke-RestMethod "$BaseUrl/payments/B1001/latest" | ConvertTo-Json -Depth 10



