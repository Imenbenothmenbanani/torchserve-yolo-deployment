# PowerShell script to test TorchServe and API Gateway inference

Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "  TorchServe & API Gateway Inference Test" -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor Cyan

# Configuration
$TORCHSERVE_URL = "http://localhost:8085/predictions/yolo"
$GATEWAY_URL = "http://localhost:8000/predict"
$SAMPLE_IMAGE = "samples/street.jpg"

# Check if sample image exists
if (-not (Test-Path $SAMPLE_IMAGE)) {
    Write-Host "❌ Error: Sample image not found at $SAMPLE_IMAGE" -ForegroundColor Red
    Write-Host "Please ensure samples/street.jpg exists" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Found sample image: $SAMPLE_IMAGE" -ForegroundColor Green
Write-Host ""

# Test 1: Health checks
Write-Host "=== Health Checks ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Testing TorchServe health..." -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://localhost:8080/ping" -Method Get -TimeoutSec 5
    if ($response.StatusCode -eq 200) {
        Write-Host "✅ TorchServe is healthy" -ForegroundColor Green
    }
}
catch {
    Write-Host "❌ TorchServe is not responding" -ForegroundColor Red
    Write-Host "Make sure TorchServe is running: docker compose ps" -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Host "Testing API Gateway health..." -ForegroundColor Yellow
try {
    $healthResponse = Invoke-RestMethod -Uri "http://localhost:8000/health" -Method Get
    $healthResponse | ConvertTo-Json -Depth 10
    Write-Host "✅ API Gateway is healthy" -ForegroundColor Green
}
catch {
    Write-Host "❌ API Gateway is not responding" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== Test 1: Direct TorchServe Inference ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Sending request to: $TORCHSERVE_URL" -ForegroundColor Yellow
Write-Host "Image: $SAMPLE_IMAGE"
Write-Host ""

try {
    $imageBytes = [System.IO.File]::ReadAllBytes((Resolve-Path $SAMPLE_IMAGE))
    $torchserveResponse = Invoke-RestMethod -Uri $TORCHSERVE_URL -Method Post -Body $imageBytes -ContentType "application/octet-stream"
    
    Write-Host "✅ TorchServe inference successful!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Response:" -ForegroundColor Cyan
    $torchserveResponse | ConvertTo-Json -Depth 10
}
catch {
    Write-Host "❌ TorchServe inference failed" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== Test 2: API Gateway Inference ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Sending request to: $GATEWAY_URL" -ForegroundColor Yellow
Write-Host "Image: $SAMPLE_IMAGE"
Write-Host ""

try {
    # Create multipart form data
    $filePath = Resolve-Path $SAMPLE_IMAGE
    $fileName = Split-Path $filePath -Leaf
    
    # Use curl for multipart upload (easier than WebRequest for files)
    $curlCommand = "curl -X POST `"$GATEWAY_URL`" -F `"file=@$SAMPLE_IMAGE`""
    $gatewayResponse = Invoke-Expression $curlCommand | ConvertFrom-Json
    
    Write-Host "✅ API Gateway inference successful!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Response:" -ForegroundColor Cyan
    $gatewayResponse | ConvertTo-Json -Depth 10
}
catch {
    Write-Host "❌ API Gateway inference failed" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "=== Test 3: List Available Models ===" -ForegroundColor Cyan
Write-Host ""

try {
    $modelsResponse = Invoke-RestMethod -Uri "http://localhost:8081/models" -Method Get
    Write-Host "Registered models:" -ForegroundColor Yellow
    $modelsResponse | ConvertTo-Json -Depth 10
}
catch {
    Write-Host "Warning: Could not fetch models list" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "✅ All tests passed!" -ForegroundColor Green
Write-Host "===================================================" -ForegroundColor Cyan
