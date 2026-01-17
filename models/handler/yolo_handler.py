"""
TorchServe handler for YOLO object detection model.

This custom handler processes images through a YOLOv8 model and returns
detection results in JSON format compatible with TorchServe.
"""

import io
import json
import logging
import os
from typing import Any, Dict, List

import torch
from PIL import Image
from ts.torch_handler.base_handler import BaseHandler
from ultralytics import YOLO

logger = logging.getLogger(__name__)


class YOLOHandler(BaseHandler):
    """
    Custom TorchServe handler for YOLOv8 object detection.
    
    This handler loads a YOLO model from .pt weights and performs inference
    on incoming images, returning bounding boxes, class labels, and confidence scores.
    """

    def __init__(self):
        super(YOLOHandler, self).__init__()
        self.model = None
        self.device = None
        self.initialized = False
        self.conf_threshold = 0.25  # Default confidence threshold
        self.iou_threshold = 0.45   # Default IoU threshold

    def initialize(self, context):
        """
        Initialize model. This will be called during model loading time.
        
        Args:
            context: TorchServe context containing model artifacts
        """
        logger.info("Initializing YOLO handler...")
        
        # Get model properties
        self.manifest = context.manifest
        properties = context.system_properties
        model_dir = properties.get("model_dir")
        
        # Set device
        self.device = torch.device(
            "cuda" if torch.cuda.is_available() else "cpu"
        )
        logger.info(f"Using device: {self.device}")
        
        # Load model weights
        model_pt_path = None
        if "serializedFile" in self.manifest["model"]:
            serialized_file = self.manifest["model"]["serializedFile"]
            model_pt_path = os.path.join(model_dir, serialized_file)
        
        if model_pt_path is None or not os.path.isfile(model_pt_path):
            # Fallback: look for any .pt file in model_dir
            for file in os.listdir(model_dir):
                if file.endswith(".pt"):
                    model_pt_path = os.path.join(model_dir, file)
                    break
        
        if model_pt_path is None or not os.path.isfile(model_pt_path):
            raise RuntimeError(
                f"Missing model .pt file in {model_dir}. "
                "Expected best.pt or weights in manifest."
            )
        
        logger.info(f"Loading YOLO model from: {model_pt_path}")
        
        # Load YOLO model
        try:
            self.model = YOLO(model_pt_path)
            self.model.to(self.device)
            logger.info("YOLO model loaded successfully")
        except Exception as e:
            logger.error(f"Failed to load YOLO model: {e}")
            raise
        
        # Get custom properties if specified
        if hasattr(context, "model_yaml_config") and context.model_yaml_config:
            if "conf_threshold" in context.model_yaml_config:
                self.conf_threshold = context.model_yaml_config["conf_threshold"]
            if "iou_threshold" in context.model_yaml_config:
                self.iou_threshold = context.model_yaml_config["iou_threshold"]
        
        logger.info(f"Conf threshold: {self.conf_threshold}, IoU threshold: {self.iou_threshold}")
        
        self.initialized = True
        logger.info("YOLO handler initialized successfully")

    def preprocess(self, data: List[Dict[str, Any]]) -> List[Image.Image]:
        """
        Preprocess incoming requests.
        
        Args:
            data: List of input data from TorchServe
            
        Returns:
            List of PIL Images ready for inference
        """
        images = []
        
        for row in data:
            # Extract image from request
            image_bytes = row.get("body")
            if image_bytes is None:
                image_bytes = row.get("data")
            
            if image_bytes is None:
                raise ValueError("No image data found in request")
            
            # Convert bytes to PIL Image
            if isinstance(image_bytes, (bytearray, bytes)):
                image = Image.open(io.BytesIO(image_bytes))
            else:
                # Already an image or other format
                image = image_bytes
            
            # Convert to RGB if necessary
            if image.mode != "RGB":
                image = image.convert("RGB")
            
            images.append(image)
            logger.debug(f"Preprocessed image: {image.size}, mode: {image.mode}")
        
        return images

    def inference(self, images: List[Image.Image]) -> List[Any]:
        """
        Run YOLO inference on preprocessed images.
        
        Args:
            images: List of PIL Images
            
        Returns:
            List of YOLO Results objects
        """
        logger.debug(f"Running inference on {len(images)} image(s)")
        
        # Run YOLO inference
        results = self.model.predict(
            images,
            conf=self.conf_threshold,
            iou=self.iou_threshold,
            device=self.device,
            verbose=False
        )
        
        logger.debug(f"Inference completed, got {len(results)} result(s)")
        return results

    def postprocess(self, inference_output: List[Any]) -> List[Dict[str, Any]]:
        """
        Convert YOLO results to JSON-serializable format.
        
        Args:
            inference_output: List of YOLO Results objects
            
        Returns:
            List of dictionaries containing detection results
        """
        responses = []
        
        for result in inference_output:
            detections = []
            
            # Extract boxes, classes, and confidence scores
            if result.boxes is not None and len(result.boxes) > 0:
                boxes = result.boxes.xyxy.cpu().numpy()  # x1, y1, x2, y2
                scores = result.boxes.conf.cpu().numpy()
                classes = result.boxes.cls.cpu().numpy()
                
                # Get class names
                names = result.names
                
                for box, score, cls in zip(boxes, scores, classes):
                    detection = {
                        "bbox": [float(box[0]), float(box[1]), float(box[2]), float(box[3])],
                        "class": int(cls),
                        "class_name": names[int(cls)],
                        "confidence": float(score)
                    }
                    detections.append(detection)
            
            # Build response
            response = {
                "detections": detections,
                "image_shape": list(result.orig_shape),
                "num_detections": len(detections)
            }
            
            responses.append(response)
            logger.debug(f"Postprocessed result: {len(detections)} detection(s)")
        
        return responses

    def handle(self, data: List[Dict[str, Any]], context) -> List[Dict[str, Any]]:
        """
        Entry point for TorchServe handler.
        
        Args:
            data: Input data from TorchServe
            context: TorchServe context
            
        Returns:
            List of prediction results
        """
        try:
            # Preprocess
            images = self.preprocess(data)
            
            # Inference
            results = self.inference(images)
            
            # Postprocess
            output = self.postprocess(results)
            
            return output
        
        except Exception as e:
            logger.error(f"Error during inference: {e}", exc_info=True)
            return [{"error": str(e)}]


# TorchServe entry point
_service = YOLOHandler()


def handle(data, context):
    """TorchServe handler entry point."""
    if not _service.initialized:
        _service.initialize(context)
    
    if data is None:
        return None
    
    return _service.handle(data, context)
