# PowerShell setup script for deploy-cv-yolo project

Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "  Deploy-CV-YOLO Setup Script" -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor Cyan

$checksPasseGlobal = $true

# Check Docker
Write-Host "`nChecking Docker... " -NoNewline -ForegroundColor Yellow
try {
    $dockerVersion = docker --version 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Found" -ForegroundColor Green
        Write-Host "  $dockerVersion"
    } else {
        throw "Docker not found"
    }
} catch {
    Write-Host "✗ Not found" -ForegroundColor Red
    Write-Host "  Please install Docker Desktop: https://docs.docker.com/desktop/install/windows-install/" -ForegroundColor Yellow
    $checksPassedGlobal = $false
}

# Check Docker Compose
Write-Host "`nChecking Docker Compose... " -NoNewline -ForegroundColor Yellow
try {
    $composeVersion = docker compose version 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Found" -ForegroundColor Green
        Write-Host "  $composeVersion"
    } else {
        throw "Docker Compose not found"
    }
} catch {
    Write-Host "✗ Not found" -ForegroundColor Red
    Write-Host "  Docker Compose is included in Docker Desktop" -ForegroundColor Yellow
    $checksPassedGlobal = $false
}

# Check model weights
Write-Host "`nChecking model weights... " -NoNewline -ForegroundColor Yellow
$weightsPath = "models\weights\best.pt"
if (Test-Path $weightsPath) {
    $size = (Get-Item $weightsPath).Length / 1MB
    Write-Host "✓ Found ($([math]::Round($size, 2)) MB)" -ForegroundColor Green
} else {
    Write-Host "⚠ Not found" -ForegroundColor Yellow
    Write-Host "  Please place your trained YOLO weights at: $weightsPath" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Options:" -ForegroundColor Cyan
    Write-Host "    1. Copy from TP6: copy ..\TP6\...\weights\best.pt models\weights\"
    Write-Host "    2. Download baseline: wget <URL> -O models\weights\best.pt"
    $checksPassedGlobal = $false
}

# Check disk space
Write-Host "`nChecking disk space... " -NoNewline -ForegroundColor Yellow
$drive = (Get-Location).Drive
$freeSpace = [math]::Round(($drive.Free / 1GB), 2)
Write-Host "✓ Available: $freeSpace GB" -ForegroundColor Green

# Check memory
Write-Host "`nChecking memory... " -NoNewline -ForegroundColor Yellow
$os = Get-CimInstance Win32_OperatingSystem
$totalRAM = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$freeRAM = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
Write-Host "✓ Total: $totalRAM GB, Available: $freeRAM GB" -ForegroundColor Green

if ($freeRAM -lt 4) {
    Write-Host "  ⚠ Warning: Less than 4GB RAM available" -ForegroundColor Yellow
    Write-Host "  Recommended: 8GB+ for optimal performance" -ForegroundColor Yellow
}

# Summary
Write-Host "`n===================================================" -ForegroundColor Cyan
if ($checksPassedGlobal) {
    Write-Host "✓ All checks passed!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Package model: .\scripts\package_mar_docker.ps1"
    Write-Host "  2. Start services: docker compose up -d"
    Write-Host "  3. Test inference: .\scripts\test_inference.ps1"
    Write-Host ""
    Write-Host "Quick start guide: Get-Content QUICKSTART.md" -ForegroundColor Cyan
    exit 0
} else {
    Write-Host "✗ Some checks failed" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please resolve the issues above before proceeding." -ForegroundColor Yellow
    exit 1
}
