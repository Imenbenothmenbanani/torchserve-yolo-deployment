@echo off
REM Package YOLO model into TorchServe Model Archive (.mar) using Docker
REM This is the recommended approach for Windows

setlocal enabledelayedexpansion

echo ===================================================
echo   TorchServe Model Archive Packager (Docker)
echo ===================================================

REM Configuration
set MODEL_NAME=yolo
set MODEL_VERSION=1.0
set HANDLER_FILE=models\handler\yolo_handler.py
set WEIGHTS_FILE=models\weights\best.pt
set OUTPUT_DIR=serving\torchserve\model-store
set REQUIREMENTS_FILE=requirements-handler.txt

REM Check if weights file exists
if not exist "%WEIGHTS_FILE%" (
    echo [ERROR] Model weights not found at %WEIGHTS_FILE%
    echo Please place your trained YOLO weights (best.pt^) in models\weights\
    exit /b 1
)

echo [OK] Found model weights: %WEIGHTS_FILE%

REM Check if handler exists
if not exist "%HANDLER_FILE%" (
    echo [ERROR] Handler not found at %HANDLER_FILE%
    exit /b 1
)

echo [OK] Found handler: %HANDLER_FILE%

REM Create output directory if needed
if not exist "%OUTPUT_DIR%" mkdir "%OUTPUT_DIR%"

REM Check if requirements file exists, create if not
if not exist "%REQUIREMENTS_FILE%" (
    echo Creating handler requirements file...
    (
        echo torch^>=2.0.0
        echo torchvision^>=0.15.0
        echo ultralytics^>=8.1.0
        echo pillow^>=10.0.0
        echo numpy^>=1.24.0
    ) > "%REQUIREMENTS_FILE%"
    echo [OK] Created %REQUIREMENTS_FILE%
)

echo.
echo Packaging model archive...
echo   Model: %MODEL_NAME% v%MODEL_VERSION%
echo   Weights: %WEIGHTS_FILE%
echo   Handler: %HANDLER_FILE%
echo   Output: %OUTPUT_DIR%\%MODEL_NAME%.mar
echo.

REM Convert Windows paths to Unix-style for Docker
set "UNIX_PWD=%CD:\=/%"
set "UNIX_HANDLER=%HANDLER_FILE:\=/%"
set "UNIX_WEIGHTS=%WEIGHTS_FILE:\=/%"
set "UNIX_OUTPUT=%OUTPUT_DIR:\=/%"
set "UNIX_REQUIREMENTS=%REQUIREMENTS_FILE:\=/%"

REM Run torch-model-archiver in Docker container
docker run --rm ^
    -v "%CD%:/workspace" ^
    -w /workspace ^
    pytorch/torchserve:latest-cpu ^
    torch-model-archiver ^
    --model-name "%MODEL_NAME%" ^
    --version "%MODEL_VERSION%" ^
    --serialized-file "%UNIX_WEIGHTS%" ^
    --handler "%UNIX_HANDLER%" ^
    --requirements-file "%UNIX_REQUIREMENTS%" ^
    --export-path "%UNIX_OUTPUT%" ^
    --force

REM Check if archive was created
if exist "%OUTPUT_DIR%\%MODEL_NAME%.mar" (
    echo.
    echo [SUCCESS] Model archive created successfully!
    echo    Location: %OUTPUT_DIR%\%MODEL_NAME%.mar
    
    REM Show file size
    for %%A in ("%OUTPUT_DIR%\%MODEL_NAME%.mar") do (
        set SIZE=%%~zA
        echo    Size: !SIZE! bytes
    )
    
    echo.
    echo Next steps:
    echo   1. Start TorchServe: docker compose up -d
    echo   2. Test inference: scripts\test_inference.cmd
) else (
    echo.
    echo [ERROR] Model archive was not created
    exit /b 1
)

endlocal
