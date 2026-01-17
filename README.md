# YOLO Model Deployment with TorchServe

[![TorchServe](https://img.shields.io/badge/TorchServe-Latest-orange)](https://pytorch.org/serve/)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.109-green)](https://fastapi.tiangolo.com/)
[![Docker](https://img.shields.io/badge/Docker-Compose-blue)](https://docs.docker.com/compose/)
[![YOLO](https://img.shields.io/badge/YOLO-v8-yellow)](https://github.com/ultralytics/ultralytics)

Complete solution for deploying YOLOv8 object detection models using TorchServe with a FastAPI Gateway.

## 🎯 Project Overview

This project implements a production-ready model serving architecture:

```
Client
  ↓
API Gateway (FastAPI) - Stable contract at /predict
  ↓
TorchServe - YOLO model inference
  ↓
Detection Results (JSON)
```

### Key Features

- ✅ **TorchServe Backend** - Production-grade PyTorch model serving
- ✅ **API Gateway Pattern** - Decoupled, stable client interface via FastAPI
- ✅ **Docker Compose** - Full infrastructure orchestration
- ✅ **Custom YOLO Handler** - Optimized for YOLOv8 models
- ✅ **Model Versioning** - Support for v1 → v2 updates and rollbacks
- ✅ **Multi-OS Scripts** - Linux, Windows, macOS compatibility
- ✅ **Health Checks** - Built-in monitoring endpoints

## 📁 Project Structure

```
deploy-cv-yolo/
├── models/
│   ├── handler/
│   │   └── yolo_handler.py         # Custom TorchServe handler
│   └── weights/
│       └── best.pt                  # Your trained YOLO weights
├── serving/
│   ├── torchserve/
│   │   ├── model-store/
│   │   │   └── yolo.mar            # Generated model archive
│   │   └── config/
│   │       └── config.properties   # TorchServe configuration
│   └── gateway/
│       ├── main.py                  # FastAPI application
│       ├── Dockerfile               # Gateway container
│       └── requirements.txt         # Python dependencies
├── scripts/
│   ├── package_mar_docker.sh       # MAR packaging (Docker, Linux/Mac)
│   ├── package_mar_docker.ps1      # MAR packaging (Docker, Windows)
│   ├── package_mar_docker.cmd      # MAR packaging (Docker, Windows cmd)
│   ├── package_mar.sh               # MAR packaging (local)
│   ├── test_inference.sh            # Test script (Linux/Mac)
│   └── test_inference.ps1           # Test script (Windows)
├── samples/
│   └── street.jpg                   # Test images
├── tests/
│   └── test_inference.py            # Python test suite
├── docker-compose.yml               # Infrastructure definition
├── requirements.txt                 # Development dependencies
└── README.md                        # This file
```

## 🚀 Quick Start

### Prerequisites

- Docker & Docker Compose installed
- Trained YOLO model weights (from TP4/TP5/TP6)
- 8GB+ RAM recommended
- (Optional) CUDA-capable GPU for faster inference

### Step 1: Clone and Setup

```bash
# Clone your fork
git clone <YOUR_FORK_URL>
cd deploy-cv-yolo

# Copy your trained weights
cp ../TP6/optuna-cv-yolo/runs/best_run/weights/best.pt models/weights/
```

### Step 2: Package Model Archive

**Linux/Mac:**
```bash
bash scripts/package_mar_docker.sh
```

**Windows PowerShell:**
```powershell
.\scripts\package_mar_docker.ps1
```

**Windows CMD:**
```cmd
scripts\package_mar_docker.cmd
```

This creates `serving/torchserve/model-store/yolo.mar`

### Step 3: Start Services

```bash
docker compose up -d --build
```

This starts:
- **TorchServe** on ports 8080-8082, 8085
- **API Gateway** on port 8000

### Step 4: Verify Deployment

Check service health:
```bash
# TorchServe health
curl http://localhost:8080/ping

# Gateway health
curl http://localhost:8000/health

# List models
curl http://localhost:8081/models
```

### Step 5: Test Inference

**Option 1: Direct TorchServe**
```bash
curl -X POST http://localhost:8085/predictions/yolo \
  -T samples/street.jpg
```

**Option 2: Via API Gateway** (recommended)
```bash
curl -X POST "http://localhost:8000/predict" \
  -F "file=@samples/street.jpg"
```

**Option 3: Automated Test Script**

Linux/Mac:
```bash
bash scripts/test_inference.sh
```

Windows:
```powershell
.\scripts\test_inference.ps1
```

Python:
```bash
python tests/test_inference.py
```

## 📖 Detailed Documentation

### TorchServe Architecture

TorchServe provides three API endpoints:

1. **Inference API** (port 8085) - Model predictions
2. **Management API** (port 8081) - Model lifecycle management
3. **Metrics API** (port 8082) - Prometheus-compatible metrics
4. **Health Check** (port 8080) - Ping endpoint

### API Gateway Endpoints

FastAPI Gateway provides:

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/` | GET | API information |
| `/health` | GET | Health status (includes TorchServe check) |
| `/predict` | POST | Single image inference |
| `/batch-predict` | POST | Batch inference (up to 10 images) |
| `/models` | GET | List available models |
| `/docs` | GET | Interactive API documentation |

### Model Handler

The custom YOLO handler (`yolo_handler.py`) implements:

- Image preprocessing (PIL → RGB conversion)
- YOLO inference with configurable thresholds
- JSON-serializable response format:
  ```json
  {
    "detections": [
      {
        "bbox": [x1, y1, x2, y2],
        "class": 0,
        "class_name": "person",
        "confidence": 0.95
      }
    ],
    "image_shape": [height, width],
    "num_detections": 1
  }
  ```

## 🔄 Model Updates & Rollback

### Update to v2

1. **Replace weights:**
   ```bash
   cp new_model_weights.pt models/weights/best.pt
   ```

2. **Regenerate MAR:**
   ```bash
   bash scripts/package_mar_docker.sh
   ```

3. **Restart TorchServe:**
   ```bash
   docker compose restart torchserve
   ```

### Rollback to v1

1. **Restore old weights:**
   ```bash
   git checkout models/weights/best.pt
   # OR
   cp backup/best_v1.pt models/weights/best.pt
   ```

2. **Regenerate MAR & restart:**
   ```bash
   bash scripts/package_mar_docker.sh
   docker compose restart torchserve
   ```

### Version Management Strategy

For production, use version suffixes:

```bash
# Package with version
torch-model-archiver --model-name yolo-v1 ...
torch-model-archiver --model-name yolo-v2 ...

# Load specific version
curl -X POST "http://localhost:8081/models?url=yolo-v1.mar"

# Switch versions
curl -X DELETE http://localhost:8081/models/yolo-v1
curl -X POST "http://localhost:8081/models?url=yolo-v2.mar"
```

## 🧪 Testing

### Unit Tests

```bash
python tests/test_inference.py
```

### Load Testing

```bash
# Install Apache Bench
sudo apt-get install apache2-utils

# Run load test
ab -n 100 -c 10 -p samples/street.jpg -T image/jpeg \
  http://localhost:8000/predict
```

### Performance Metrics

Access Prometheus metrics:
```bash
curl http://localhost:8082/metrics
```

## 🐛 Troubleshooting

### TorchServe Not Starting

**Issue:** Container exits immediately

**Solutions:**
1. Check logs: `docker compose logs torchserve`
2. Verify MAR file exists: `ls -lh serving/torchserve/model-store/`
3. Check config: `cat serving/torchserve/config/config.properties`

### Model Not Loading

**Issue:** 404 on predictions endpoint

**Solutions:**
1. List models: `curl http://localhost:8081/models`
2. Manually register: `curl -X POST "http://localhost:8081/models?url=yolo.mar"`
3. Check TorchServe logs: `docker compose logs torchserve`

### Gateway Can't Reach TorchServe

**Issue:** Gateway returns "TorchServe unreachable"

**Solutions:**
1. Check network: `docker compose ps`
2. Verify TorchServe health: `curl http://localhost:8080/ping`
3. Check Docker network: `docker network inspect deploy-cv-yolo_serving-network`

### Out of Memory

**Issue:** Container killed due to OOM

**Solutions:**
1. Reduce workers in `config.properties`: `default_workers_per_model=1`
2. Increase Docker memory limit: Docker Desktop → Settings → Resources
3. Use batch size 1: Update handler config

### Slow Inference

**Issue:** Predictions take >5 seconds

**Solutions:**
1. Switch to GPU image: `pytorch/torchserve:latest-gpu`
2. Reduce image size in preprocessing
3. Enable model optimization (TorchScript)
4. Increase workers (if CPU bound)

## 🔧 Configuration

### TorchServe Configuration

Edit `serving/torchserve/config/config.properties`:

```properties
# Workers per model (CPU: 1-2, GPU: 1-4)
default_workers_per_model=2

# Request timeout (seconds)
default_response_timeout=120

# Batch size (set to 1 for real-time)
batchSize=1

# Max batch delay (ms)
maxBatchDelay=100
```

### Gateway Configuration

Environment variables in `docker-compose.yml`:

```yaml
environment:
  - TORCHSERVE_HOST=torchserve
  - TORCHSERVE_PORT=8085
  - MODEL_NAME=yolo
  - GATEWAY_PORT=8000
```

### Handler Configuration

Modify thresholds in `models/handler/yolo_handler.py`:

```python
self.conf_threshold = 0.25  # Confidence threshold
self.iou_threshold = 0.45   # IoU threshold for NMS
```

## 📊 Monitoring

### Health Endpoints

```bash
# TorchServe
curl http://localhost:8080/ping

# Gateway
curl http://localhost:8000/health

# Get detailed model info
curl http://localhost:8081/models/yolo
```

### Metrics Collection

TorchServe exposes Prometheus metrics at `http://localhost:8082/metrics`:

- Request count
- Latency percentiles (p50, p90, p99)
- Queue size
- Worker utilization
- Error rates

## 🏗️ Architecture Benefits

### Why API Gateway?

1. **Stable Contract**: Client doesn't depend on TorchServe specifics
2. **Backend Flexibility**: Can switch to TF Serving, ONNX Runtime, etc.
3. **Additional Logic**: Authentication, rate limiting, preprocessing
4. **Monitoring**: Centralized logging and metrics
5. **Error Handling**: Consistent error responses

### Production Considerations

For production deployment:

1. **Add Authentication**: JWT tokens, API keys
2. **Enable HTTPS**: TLS/SSL certificates
3. **Load Balancing**: Multiple TorchServe replicas
4. **Caching**: Redis for frequently requested predictions
5. **Monitoring**: Prometheus + Grafana
6. **Logging**: ELK stack or CloudWatch
7. **Auto-scaling**: Kubernetes HPA
8. **A/B Testing**: Traffic splitting between model versions

## 📝 TP7 Report Template

See [reports/tp7_report.md](reports/tp7_report.md) for the deliverable template.

## 🎓 Learning Objectives

After completing this TP, you should understand:

- ✅ TorchServe model serving architecture
- ✅ Model Archive (.mar) packaging
- ✅ Custom handler implementation
- ✅ API Gateway pattern benefits
- ✅ Docker Compose orchestration
- ✅ Model versioning strategies
- ✅ Production deployment considerations
- ✅ Inference testing and monitoring

## 🤝 Contributing

Improvements welcome! Areas for enhancement:

- ONNX export support
- GPU optimization
- Kubernetes deployment manifests
- GitLab CI/CD pipeline
- Performance benchmarks
- Additional model formats (TensorRT, OpenVINO)

## 📚 Additional Resources

- [TorchServe Documentation](https://pytorch.org/serve/)
- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [YOLO Ultralytics](https://docs.ultralytics.com/)
- [Docker Compose Guide](https://docs.docker.com/compose/)
- [Model Serving Best Practices](https://neptune.ai/blog/model-serving-best-practices)

## 📄 License

This project is for educational purposes (MLOps course).

---

<div align="center">

**Réalisé par Imen BEN OTHMEN BANANI*

*Sous la supervision de Dr. Salah GONTARA*

École Polytechnique Sousse | 2025-2026

</div>