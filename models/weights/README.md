# Model Weights Directory

## Overview

Place your trained YOLO model weights in this directory.

## Required File

- `best.pt` - Your trained YOLOv8 model weights from previous TPs

## Where to Get Weights

You should use weights from your previous MLOps TPs:

1. **From TP4**: `TP4/runs/yolov8n_*/weights/best.pt`
2. **From TP5**: `TP5/zenml-cv-yolo-main/runs/train/*/weights/best.pt`
3. **From TP6**: `TP6/optuna-cv-yolo/runs/yolov8n_*/weights/best.pt`

## How to Add Weights

### Option 1: Copy from Previous TP
```bash
# Example: Copy from TP6
cp ../TP6/optuna-cv-yolo/runs/yolov8n_e3_sz416_lr0.005_s42/weights/best.pt ./best.pt
```

### Option 2: Download Pre-trained Weights (for testing)
```bash
# Download YOLOv8 nano baseline
wget https://github.com/ultralytics/assets/releases/download/v0.0.0/yolov8n.pt -O best.pt
```

## Verification

After placing `best.pt` in this directory, verify:

```bash
ls -lh best.pt
```

You should see a file around 6-10 MB in size for YOLOv8 nano.

## Important Notes

- **Do not commit large weight files to Git** - use DVC or Git LFS
- The `.gitignore` is configured to ignore `*.pt` files except this README
- For production, consider using model versioning (MLflow Model Registry, DVC, etc.)

## Model Archive Generation

The `best.pt` file will be packaged into a TorchServe Model Archive (`.mar`) file:

```bash
bash scripts/package_mar_docker.sh
```

This creates: `serving/torchserve/model-store/yolo.mar`
