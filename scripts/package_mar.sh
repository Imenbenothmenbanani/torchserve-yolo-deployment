#!/bin/bash
#
# Package YOLO model into TorchServe Model Archive (.mar) locally
# Requires torch-model-archiver to be installed
#

set -e

echo "==================================================="
echo "  TorchServe Model Archive Packager (Local)"
echo "==================================================="

# Check if torch-model-archiver is installed
if ! command -v torch-model-archiver &> /dev/null; then
    echo "❌ Error: torch-model-archiver not found"
    echo ""
    echo "Install with:"
    echo "  pip install torchserve torch-model-archiver"
    echo ""
    echo "Or use Docker-based packaging:"
    echo "  bash scripts/package_mar_docker.sh"
    exit 1
fi

# Configuration
MODEL_NAME="yolo"
MODEL_VERSION="1.0"
HANDLER_FILE="models/handler/yolo_handler.py"
WEIGHTS_FILE="models/weights/best.pt"
OUTPUT_DIR="serving/torchserve/model-store"
REQUIREMENTS_FILE="requirements-handler.txt"

# Check if weights file exists
if [ ! -f "$WEIGHTS_FILE" ]; then
    echo "❌ Error: Model weights not found at $WEIGHTS_FILE"
    echo "Please place your trained YOLO weights (best.pt) in models/weights/"
    exit 1
fi

echo "✓ Found model weights: $WEIGHTS_FILE"

# Check if handler exists
if [ ! -f "$HANDLER_FILE" ]; then
    echo "❌ Error: Handler not found at $HANDLER_FILE"
    exit 1
fi

echo "✓ Found handler: $HANDLER_FILE"

# Create output directory if needed
mkdir -p "$OUTPUT_DIR"

# Check if requirements file exists, create if not
if [ ! -f "$REQUIREMENTS_FILE" ]; then
    echo "Creating handler requirements file..."
    cat > "$REQUIREMENTS_FILE" << 'EOF'
torch>=2.0.0
torchvision>=0.15.0
ultralytics>=8.1.0
pillow>=10.0.0
numpy>=1.24.0
EOF
    echo "✓ Created $REQUIREMENTS_FILE"
fi

echo ""
echo "Packaging model archive..."
echo "  Model: $MODEL_NAME v$MODEL_VERSION"
echo "  Weights: $WEIGHTS_FILE"
echo "  Handler: $HANDLER_FILE"
echo "  Output: $OUTPUT_DIR/$MODEL_NAME.mar"
echo ""

# Run torch-model-archiver
torch-model-archiver \
    --model-name "$MODEL_NAME" \
    --version "$MODEL_VERSION" \
    --serialized-file "$WEIGHTS_FILE" \
    --handler "$HANDLER_FILE" \
    --requirements-file "$REQUIREMENTS_FILE" \
    --export-path "$OUTPUT_DIR" \
    --force

# Check if archive was created
if [ -f "$OUTPUT_DIR/$MODEL_NAME.mar" ]; then
    echo ""
    echo "✅ Model archive created successfully!"
    echo "   Location: $OUTPUT_DIR/$MODEL_NAME.mar"
    
    # Show file size
    if command -v du &> /dev/null; then
        SIZE=$(du -h "$OUTPUT_DIR/$MODEL_NAME.mar" | cut -f1)
        echo "   Size: $SIZE"
    fi
    
    echo ""
    echo "Next steps:"
    echo "  1. Start TorchServe: docker compose up -d"
    echo "  2. Test inference: bash scripts/test_inference.sh"
else
    echo ""
    echo "❌ Error: Model archive was not created"
    exit 1
fi
