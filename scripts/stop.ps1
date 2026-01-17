# PowerShell script to stop and clean up all services

Write-Host "Stopping all services..." -ForegroundColor Yellow
docker compose down

Write-Host ""
Write-Host "Cleaning up containers..." -ForegroundColor Yellow
docker compose rm -f

Write-Host ""
Write-Host "✓ Services stopped and cleaned up." -ForegroundColor Green
Write-Host ""
Write-Host "To start again: docker compose up -d" -ForegroundColor Cyan
