"""
Python test script for TorchServe and API Gateway inference.
Provides detailed output and error handling.
"""

import json
import sys
from pathlib import Path

import requests

# Configuration
TORCHSERVE_URL = "http://localhost:8085/predictions/yolo"
GATEWAY_URL = "http://localhost:8000/predict"
SAMPLE_IMAGE = "samples/street.jpg"


def print_header(text):
    """Print formatted header."""
    print("\n" + "=" * 60)
    print(f"  {text}")
    print("=" * 60 + "\n")


def print_response(response_data, title="Response"):
    """Print formatted JSON response."""
    print(f"\n{title}:")
    print(json.dumps(response_data, indent=2))


def test_health_checks():
    """Test health endpoints."""
    print_header("Health Checks")
    
    # TorchServe health
    print("Testing TorchServe health...")
    try:
        response = requests.get("http://localhost:8080/ping", timeout=5)
        if response.status_code == 200:
            print("✅ TorchServe is healthy")
        else:
            print(f"❌ TorchServe returned status {response.status_code}")
            return False
    except Exception as e:
        print(f"❌ TorchServe is not responding: {e}")
        print("Make sure TorchServe is running: docker compose ps")
        return False
    
    # Gateway health
    print("\nTesting API Gateway health...")
    try:
        response = requests.get("http://localhost:8000/health", timeout=5)
        if response.status_code == 200:
            print("✅ API Gateway is healthy")
            print_response(response.json(), "Health Status")
        else:
            print(f"❌ Gateway returned status {response.status_code}")
            return False
    except Exception as e:
        print(f"❌ API Gateway is not responding: {e}")
        return False
    
    return True


def test_torchserve_inference():
    """Test direct TorchServe inference."""
    print_header("Test 1: Direct TorchServe Inference")
    
    # Check if image exists
    image_path = Path(SAMPLE_IMAGE)
    if not image_path.exists():
        print(f"❌ Error: Sample image not found at {SAMPLE_IMAGE}")
        return False
    
    print(f"Sending request to: {TORCHSERVE_URL}")
    print(f"Image: {SAMPLE_IMAGE}")
    
    try:
        with open(image_path, "rb") as f:
            image_data = f.read()
        
        response = requests.post(
            TORCHSERVE_URL,
            data=image_data,
            headers={"Content-Type": "application/octet-stream"},
            timeout=30
        )
        
        if response.status_code == 200:
            print("✅ TorchServe inference successful!")
            result = response.json()
            print_response(result)
            
            # Extract detection count
            if isinstance(result, list) and len(result) > 0:
                num_detections = result[0].get("num_detections", 0)
                print(f"\n📊 Detected {num_detections} object(s)")
            
            return True
        else:
            print(f"❌ TorchServe inference failed: {response.status_code}")
            print(f"Response: {response.text}")
            return False
    
    except Exception as e:
        print(f"❌ TorchServe inference failed: {e}")
        return False


def test_gateway_inference():
    """Test API Gateway inference."""
    print_header("Test 2: API Gateway Inference")
    
    # Check if image exists
    image_path = Path(SAMPLE_IMAGE)
    if not image_path.exists():
        print(f"❌ Error: Sample image not found at {SAMPLE_IMAGE}")
        return False
    
    print(f"Sending request to: {GATEWAY_URL}")
    print(f"Image: {SAMPLE_IMAGE}")
    
    try:
        with open(image_path, "rb") as f:
            files = {"file": (image_path.name, f, "image/jpeg")}
            response = requests.post(GATEWAY_URL, files=files, timeout=30)
        
        if response.status_code == 200:
            print("✅ API Gateway inference successful!")
            result = response.json()
            print_response(result)
            
            # Extract detection count from nested structure
            if "predictions" in result and isinstance(result["predictions"], list):
                if len(result["predictions"]) > 0:
                    num_detections = result["predictions"][0].get("num_detections", 0)
                    print(f"\n📊 Detected {num_detections} object(s)")
            
            return True
        else:
            print(f"❌ API Gateway inference failed: {response.status_code}")
            print(f"Response: {response.text}")
            return False
    
    except Exception as e:
        print(f"❌ API Gateway inference failed: {e}")
        return False


def test_list_models():
    """Test listing available models."""
    print_header("Test 3: List Available Models")
    
    try:
        response = requests.get("http://localhost:8081/models", timeout=5)
        
        if response.status_code == 200:
            models = response.json()
            print("Registered models:")
            print_response(models)
            return True
        else:
            print(f"Warning: Could not fetch models list (status {response.status_code})")
            return True  # Non-critical
    
    except Exception as e:
        print(f"Warning: Could not fetch models list: {e}")
        return True  # Non-critical


def main():
    """Run all tests."""
    print_header("TorchServe & API Gateway Inference Test")
    
    # Run tests
    tests = [
        ("Health Checks", test_health_checks),
        ("TorchServe Inference", test_torchserve_inference),
        ("Gateway Inference", test_gateway_inference),
        ("List Models", test_list_models),
    ]
    
    results = []
    for test_name, test_func in tests:
        try:
            success = test_func()
            results.append((test_name, success))
        except KeyboardInterrupt:
            print("\n\n⚠️ Tests interrupted by user")
            sys.exit(1)
        except Exception as e:
            print(f"\n❌ Unexpected error in {test_name}: {e}")
            results.append((test_name, False))
    
    # Print summary
    print_header("Test Summary")
    
    for test_name, success in results:
        status = "✅ PASSED" if success else "❌ FAILED"
        print(f"{status}: {test_name}")
    
    all_passed = all(success for _, success in results)
    
    if all_passed:
        print("\n" + "=" * 60)
        print("✅ All tests passed!")
        print("=" * 60)
        return 0
    else:
        print("\n" + "=" * 60)
        print("❌ Some tests failed")
        print("=" * 60)
        return 1


if __name__ == "__main__":
    sys.exit(main())
