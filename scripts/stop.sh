#!/bin/bash
#
# Stop and clean up all services
#

echo "Stopping all services..."
docker compose down

echo ""
echo "Cleaning up containers..."
docker compose rm -f

echo ""
echo "Services stopped and cleaned up."
echo ""
echo "To start again: docker compose up -d"
