# Sample Images

This directory contains sample images for testing YOLO object detection inference.

## Contents

- `street.jpg` - Street scene with people, vehicles, etc.
- `person.jpg` - Person detection test image
- `objects.jpg` - Multiple object types

## Usage

### Test with TorchServe (Direct)
```bash
curl -X POST http://localhost:8085/predictions/yolo \
  -T samples/street.jpg
```

### Test with API Gateway
```bash
curl -X POST "http://localhost:8000/predict" \
  -F "file=@samples/street.jpg"
```

### Test with Python
```python
import requests

with open("samples/street.jpg", "rb") as f:
    files = {"file": ("street.jpg", f, "image/jpeg")}
    response = requests.post("http://localhost:8000/predict", files=files)
    print(response.json())
```

## Adding Your Own Images

1. Place images in this directory
2. Supported formats: JPG, JPEG, PNG, BMP
3. Recommended size: Under 5 MB
4. Test with the scripts in `scripts/` directory

## Expected Results

The YOLO model will detect objects from the COCO dataset classes:
- person, bicycle, car, motorcycle, airplane, bus, train, truck, boat
- traffic light, fire hydrant, stop sign, parking meter, bench
- bird, cat, dog, horse, sheep, cow, elephant, bear, zebra, giraffe
- and many more...

Each detection includes:
- Bounding box coordinates (x1, y1, x2, y2)
- Class name
- Confidence score (0.0 to 1.0)

## Note

If sample images are not provided, you can:
1. Use images from previous TPs (TP4/TP5/TP6 data directories)
2. Download COCO validation images
3. Use your own test images
