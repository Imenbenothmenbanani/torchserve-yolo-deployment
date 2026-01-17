"""
FastAPI Gateway for TorchServe YOLO inference.

This API Gateway provides a stable, simple contract for clients while
decoupling them from the underlying TorchServe implementation.
"""

import logging
import os
from io import BytesIO
from typing import Dict, List

import httpx
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from PIL import Image

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)

# Initialize FastAPI app
app = FastAPI(
    title="YOLO Detection API Gateway",
    description="API Gateway for YOLO object detection via TorchServe",
    version="1.0.0"
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Configuration
TORCHSERVE_HOST = os.getenv("TORCHSERVE_HOST", "torchserve")
TORCHSERVE_PORT = int(os.getenv("TORCHSERVE_PORT", "8085"))
MODEL_NAME = os.getenv("MODEL_NAME", "yolo")
TORCHSERVE_URL = f"http://{TORCHSERVE_HOST}:{TORCHSERVE_PORT}/predictions/{MODEL_NAME}"

# Allowed image formats
ALLOWED_EXTENSIONS = {"jpg", "jpeg", "png", "bmp", "gif"}
MAX_IMAGE_SIZE = 10 * 1024 * 1024  # 10 MB


def validate_image(file: UploadFile) -> None:
    """
    Validate uploaded image file.
    
    Args:
        file: Uploaded file from FastAPI
        
    Raises:
        HTTPException: If validation fails
    """
    # Check file extension
    if file.filename:
        ext = file.filename.split(".")[-1].lower()
        if ext not in ALLOWED_EXTENSIONS:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid file extension. Allowed: {ALLOWED_EXTENSIONS}"
            )
    
    # Check content type
    if file.content_type and not file.content_type.startswith("image/"):
        raise HTTPException(
            status_code=400,
            detail=f"Invalid content type: {file.content_type}"
        )


@app.get("/")
async def root():
    """Root endpoint with API information."""
    return {
        "service": "YOLO Detection API Gateway",
        "version": "1.0.0",
        "status": "running",
        "endpoints": {
            "predict": "/predict",
            "health": "/health",
            "docs": "/docs"
        }
    }


@app.get("/health")
async def health():
    """
    Health check endpoint.
    
    Checks connectivity to TorchServe backend.
    """
    try:
        async with httpx.AsyncClient(timeout=5.0) as client:
            # Check TorchServe health
            health_url = f"http://{TORCHSERVE_HOST}:8080/ping"
            response = await client.get(health_url)
            torchserve_healthy = response.status_code == 200
        
        return {
            "status": "healthy" if torchserve_healthy else "degraded",
            "gateway": "ok",
            "torchserve": "ok" if torchserve_healthy else "unreachable",
            "model": MODEL_NAME
        }
    
    except Exception as e:
        logger.error(f"Health check failed: {e}")
        return JSONResponse(
            status_code=503,
            content={
                "status": "unhealthy",
                "gateway": "ok",
                "torchserve": "error",
                "error": str(e)
            }
        )


@app.post("/predict")
async def predict(file: UploadFile = File(...)) -> Dict:
    """
    Run object detection on uploaded image.
    
    Args:
        file: Image file uploaded by client
        
    Returns:
        Detection results with bounding boxes, classes, and confidence scores
        
    Raises:
        HTTPException: If prediction fails
    """
    logger.info(f"Received prediction request for file: {file.filename}")
    
    # Validate image
    validate_image(file)
    
    try:
        # Read and validate image
        contents = await file.read()
        
        if len(contents) > MAX_IMAGE_SIZE:
            raise HTTPException(
                status_code=400,
                detail=f"Image too large. Max size: {MAX_IMAGE_SIZE} bytes"
            )
        
        # Verify it's a valid image
        try:
            img = Image.open(BytesIO(contents))
            img.verify()  # Verify it's a valid image
            logger.info(f"Image validated: {img.size}, mode: {img.mode}")
        except Exception as e:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid image file: {str(e)}"
            )
        
        # Forward to TorchServe
        logger.info(f"Forwarding request to TorchServe: {TORCHSERVE_URL}")
        
        async with httpx.AsyncClient(timeout=30.0) as client:
            response = await client.post(
                TORCHSERVE_URL,
                content=contents,
                headers={"Content-Type": file.content_type or "application/octet-stream"}
            )
            
            # Check response status
            if response.status_code != 200:
                logger.error(f"TorchServe error: {response.status_code} - {response.text}")
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"TorchServe error: {response.text}"
                )
            
            # Parse response
            result = response.json()
            
            logger.info(f"Prediction successful: {result.get('num_detections', 0)} detections")
            
            return {
                "success": True,
                "filename": file.filename,
                "model": MODEL_NAME,
                "predictions": result
            }
    
    except HTTPException:
        raise
    
    except Exception as e:
        logger.error(f"Prediction failed: {e}", exc_info=True)
        raise HTTPException(
            status_code=500,
            detail=f"Prediction failed: {str(e)}"
        )


@app.post("/batch-predict")
async def batch_predict(files: List[UploadFile] = File(...)) -> Dict:
    """
    Run object detection on multiple images.
    
    Args:
        files: List of image files
        
    Returns:
        List of detection results
    """
    if len(files) > 10:
        raise HTTPException(
            status_code=400,
            detail="Maximum 10 images per batch request"
        )
    
    results = []
    
    for file in files:
        try:
            # Process each image
            result = await predict(file)
            results.append(result)
        
        except HTTPException as e:
            results.append({
                "success": False,
                "filename": file.filename,
                "error": e.detail
            })
    
    return {
        "success": True,
        "total": len(files),
        "results": results
    }


@app.get("/models")
async def list_models():
    """
    List available models in TorchServe.
    
    Returns:
        List of registered models
    """
    try:
        async with httpx.AsyncClient(timeout=5.0) as client:
            models_url = f"http://{TORCHSERVE_HOST}:8081/models"
            response = await client.get(models_url)
            
            if response.status_code == 200:
                return response.json()
            else:
                raise HTTPException(
                    status_code=response.status_code,
                    detail="Failed to fetch models from TorchServe"
                )
    
    except Exception as e:
        logger.error(f"Failed to list models: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"Failed to list models: {str(e)}"
        )


if __name__ == "__main__":
    import uvicorn
    
    port = int(os.getenv("GATEWAY_PORT", "8000"))
    
    logger.info(f"Starting API Gateway on port {port}")
    logger.info(f"TorchServe backend: {TORCHSERVE_URL}")
    
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=port,
        reload=False,
        log_level="info"
    )
