# PowerShell script to package YOLO model into TorchServe Model Archive
# Using Docker (recommended for Windows)

Write-Host "===================================================" -ForegroundColor Cyan
Write-Host "  TorchServe Model Archive Packager (Docker)" -ForegroundColor Cyan
Write-Host "===================================================" -ForegroundColor Cyan

# Configuration
$MODEL_NAME = "yolo"
$MODEL_VERSION = "1.0"
$HANDLER_FILE = "models/handler/yolo_handler.py"
$WEIGHTS_FILE = "models/weights/best.pt"
$OUTPUT_DIR = "serving/torchserve/model-store"
$REQUIREMENTS_FILE = "requirements-handler.txt"

# Check if weights file exists
if (-not (Test-Path $WEIGHTS_FILE)) {
    Write-Host "❌ Error: Model weights not found at $WEIGHTS_FILE" -ForegroundColor Red
    Write-Host "Please place your trained YOLO weights (best.pt) in models/weights/" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Found model weights: $WEIGHTS_FILE" -ForegroundColor Green

# Check if handler exists
if (-not (Test-Path $HANDLER_FILE)) {
    Write-Host "❌ Error: Handler not found at $HANDLER_FILE" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Found handler: $HANDLER_FILE" -ForegroundColor Green

# Create output directory if needed
if (-not (Test-Path $OUTPUT_DIR)) {
    New-Item -ItemType Directory -Path $OUTPUT_DIR -Force | Out-Null
}

# Check if requirements file exists, create if not
if (-not (Test-Path $REQUIREMENTS_FILE)) {
    Write-Host "Creating handler requirements file..." -ForegroundColor Yellow
    @"
torch>=2.0.0
torchvision>=0.15.0
ultralytics>=8.1.0
pillow>=10.0.0
numpy>=1.24.0
"@ | Out-File -FilePath $REQUIREMENTS_FILE -Encoding utf8
    Write-Host "✓ Created $REQUIREMENTS_FILE" -ForegroundColor Green
}

Write-Host ""
Write-Host "Packaging model archive..." -ForegroundColor Cyan
Write-Host "  Model: $MODEL_NAME v$MODEL_VERSION"
Write-Host "  Weights: $WEIGHTS_FILE"
Write-Host "  Handler: $HANDLER_FILE"
Write-Host "  Output: $OUTPUT_DIR/$MODEL_NAME.mar"
Write-Host ""

# Get current directory for Docker mount
$currentDir = (Get-Location).Path

# Run torch-model-archiver in Docker container
docker run --rm `
    -v "${currentDir}:/workspace" `
    -w /workspace `
    pytorch/torchserve:latest-cpu `
    torch-model-archiver `
    --model-name "$MODEL_NAME" `
    --version "$MODEL_VERSION" `
    --serialized-file "$WEIGHTS_FILE" `
    --handler "$HANDLER_FILE" `
    --requirements-file "$REQUIREMENTS_FILE" `
    --export-path "$OUTPUT_DIR" `
    --force

# Check if archive was created
$marFile = Join-Path $OUTPUT_DIR "$MODEL_NAME.mar"
if (Test-Path $marFile) {
    Write-Host ""
    Write-Host "✅ Model archive created successfully!" -ForegroundColor Green
    Write-Host "   Location: $marFile"
    
    # Show file size
    $size = (Get-Item $marFile).Length
    $sizeMB = [math]::Round($size / 1MB, 2)
    Write-Host "   Size: $sizeMB MB"
    
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Start TorchServe: docker compose up -d"
    Write-Host "  2. Test inference: .\scripts\test_inference.ps1"
}
else {
    Write-Host ""
    Write-Host "❌ Error: Model archive was not created" -ForegroundColor Red
    exit 1
}
