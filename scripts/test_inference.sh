#!/bin/bash
#
# Test TorchServe and API Gateway inference
#

set -e

echo "==================================================="
echo "  TorchServe & API Gateway Inference Test"
echo "==================================================="

# Configuration
TORCHSERVE_URL="http://localhost:8085/predictions/yolo"
GATEWAY_URL="http://localhost:8000/predict"
SAMPLE_IMAGE="samples/street.jpg"

# Check if sample image exists
if [ ! -f "$SAMPLE_IMAGE" ]; then
    echo "❌ Error: Sample image not found at $SAMPLE_IMAGE"
    echo "Please ensure samples/street.jpg exists"
    exit 1
fi

echo "✓ Found sample image: $SAMPLE_IMAGE"
echo ""

# Test 1: Health checks
echo "=== Health Checks ==="
echo ""

echo "Testing TorchServe health..."
if curl -f -s http://localhost:8080/ping > /dev/null; then
    echo "✅ TorchServe is healthy"
else
    echo "❌ TorchServe is not responding"
    echo "Make sure TorchServe is running: docker compose ps"
    exit 1
fi

echo ""
echo "Testing API Gateway health..."
HEALTH_RESPONSE=$(curl -s http://localhost:8000/health)
echo "$HEALTH_RESPONSE" | python3 -m json.tool || echo "$HEALTH_RESPONSE"

echo ""
echo "=== Test 1: Direct TorchServe Inference ==="
echo ""
echo "Sending request to: $TORCHSERVE_URL"
echo "Image: $SAMPLE_IMAGE"
echo ""

TORCHSERVE_RESPONSE=$(curl -s -X POST "$TORCHSERVE_URL" -T "$SAMPLE_IMAGE")

if [ -n "$TORCHSERVE_RESPONSE" ]; then
    echo "✅ TorchServe inference successful!"
    echo ""
    echo "Response:"
    echo "$TORCHSERVE_RESPONSE" | python3 -m json.tool || echo "$TORCHSERVE_RESPONSE"
else
    echo "❌ TorchServe inference failed"
    exit 1
fi

echo ""
echo "=== Test 2: API Gateway Inference ==="
echo ""
echo "Sending request to: $GATEWAY_URL"
echo "Image: $SAMPLE_IMAGE"
echo ""

GATEWAY_RESPONSE=$(curl -s -X POST "$GATEWAY_URL" -F "file=@$SAMPLE_IMAGE")

if [ -n "$GATEWAY_RESPONSE" ]; then
    echo "✅ API Gateway inference successful!"
    echo ""
    echo "Response:"
    echo "$GATEWAY_RESPONSE" | python3 -m json.tool || echo "$GATEWAY_RESPONSE"
else
    echo "❌ API Gateway inference failed"
    exit 1
fi

echo ""
echo "=== Test 3: List Available Models ==="
echo ""

MODELS_RESPONSE=$(curl -s http://localhost:8081/models)
echo "Registered models:"
echo "$MODELS_RESPONSE" | python3 -m json.tool || echo "$MODELS_RESPONSE"

echo ""
echo "==================================================="
echo "✅ All tests passed!"
echo "==================================================="
