# TorchServe Model Store

This directory contains the packaged TorchServe Model Archives (.mar files).

## Contents

After running the packaging script, you will find:

- `yolo.mar` - The packaged YOLO model archive ready for TorchServe deployment

## Generating the Model Archive

Run the packaging script to generate the `.mar` file:

```bash
# Recommended: Using Docker
bash scripts/package_mar_docker.sh

# Alternative: Local packaging
bash scripts/package_mar.sh
```

## Model Archive Contents

The `yolo.mar` file packages:
- Model weights (`best.pt`)
- Custom handler (`yolo_handler.py`)
- Dependencies and metadata

## Deployment

The Docker Compose setup automatically mounts this directory:

```yaml
volumes:
  - ./serving/torchserve/model-store:/home/model-server/model-store
```

TorchServe loads models from this directory on startup.

## Management

### Load Model (if not auto-loaded)
```bash
curl -X POST "http://localhost:8081/models?url=yolo.mar"
```

### List Models
```bash
curl http://localhost:8081/models
```

### Unregister Model
```bash
curl -X DELETE http://localhost:8081/models/yolo
```

## Version Management

For model versioning:

1. Rename archives with version suffix: `yolo-v1.mar`, `yolo-v2.mar`
2. Update `config.properties` to specify which version to load
3. Use TorchServe management API to switch between versions

## Important Notes

- Do not commit `.mar` files to Git (they are binary and large)
- `.gitignore` is configured to exclude `*.mar` files
- Generate fresh `.mar` files when deploying to different environments
