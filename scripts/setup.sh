#!/bin/bash
#
# Setup script for deploy-cv-yolo project
# Validates environment and prepares for deployment
#

set -e

echo "==================================================="
echo "  Deploy-CV-YOLO Setup Script"
echo "==================================================="

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check functions
check_docker() {
    echo -n "Checking Docker... "
    if command -v docker &> /dev/null; then
        echo -e "${GREEN}✓${NC} Found"
        docker --version
        return 0
    else
        echo -e "${RED}✗${NC} Not found"
        echo "Please install Docker: https://docs.docker.com/get-docker/"
        return 1
    fi
}

check_docker_compose() {
    echo -n "Checking Docker Compose... "
    if docker compose version &> /dev/null; then
        echo -e "${GREEN}✓${NC} Found"
        docker compose version
        return 0
    else
        echo -e "${RED}✗${NC} Not found"
        echo "Please install Docker Compose: https://docs.docker.com/compose/install/"
        return 1
    fi
}

check_weights() {
    echo -n "Checking model weights... "
    if [ -f "models/weights/best.pt" ]; then
        SIZE=$(du -h models/weights/best.pt | cut -f1)
        echo -e "${GREEN}✓${NC} Found (${SIZE})"
        return 0
    else
        echo -e "${YELLOW}⚠${NC} Not found"
        echo "Please place your trained YOLO weights at: models/weights/best.pt"
        echo ""
        echo "Options:"
        echo "  1. Copy from TP6: cp ../TP6/.../weights/best.pt models/weights/"
        echo "  2. Download baseline: wget <URL> -O models/weights/best.pt"
        return 1
    fi
}

check_disk_space() {
    echo -n "Checking disk space... "
    AVAILABLE=$(df -h . | awk 'NR==2 {print $4}')
    echo -e "${GREEN}✓${NC} Available: ${AVAILABLE}"
}

check_memory() {
    echo -n "Checking memory... "
    if command -v free &> /dev/null; then
        TOTAL=$(free -h | awk 'NR==2 {print $2}')
        AVAILABLE=$(free -h | awk 'NR==2 {print $7}')
        echo -e "${GREEN}✓${NC} Total: ${TOTAL}, Available: ${AVAILABLE}"
        
        # Warn if less than 4GB available
        AVAILABLE_MB=$(free -m | awk 'NR==2 {print $7}')
        if [ "$AVAILABLE_MB" -lt 4096 ]; then
            echo -e "${YELLOW}⚠${NC} Warning: Less than 4GB RAM available"
            echo "  Recommended: 8GB+ for optimal performance"
        fi
    else
        echo -e "${YELLOW}⚠${NC} Cannot check (free command not available)"
    fi
}

# Main checks
echo ""
echo "=== Environment Validation ==="
echo ""

CHECKS_PASSED=true

check_docker || CHECKS_PASSED=false
echo ""

check_docker_compose || CHECKS_PASSED=false
echo ""

check_weights || CHECKS_PASSED=false
echo ""

check_disk_space
echo ""

check_memory
echo ""

# Summary
echo "==================================================="
if [ "$CHECKS_PASSED" = true ]; then
    echo -e "${GREEN}✓ All checks passed!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Package model: bash scripts/package_mar_docker.sh"
    echo "  2. Start services: docker compose up -d"
    echo "  3. Test inference: bash scripts/test_inference.sh"
    echo ""
    echo "Quick start guide: cat QUICKSTART.md"
    exit 0
else
    echo -e "${RED}✗ Some checks failed${NC}"
    echo ""
    echo "Please resolve the issues above before proceeding."
    exit 1
fi
