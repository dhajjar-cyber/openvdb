#!/bin/bash
# ============================================================================
# fVDB WSL2 Setup Script
# Sets up fVDB environment in WSL2 Ubuntu
# Run from WSL: bash /mnt/c/workspace/DeepSight/3DGS/fvdb/setup_fvdb_wsl.sh
# ============================================================================

set -e  # Exit on error

echo "============================================================================"
echo "fVDB WSL2 Environment Setup"
echo "============================================================================"
echo ""

# Update system packages
echo "[1/7] Updating system packages..."
sudo apt-get update
sudo apt-get install -y build-essential wget curl git

# Check CUDA support
echo ""
echo "[2/7] Checking NVIDIA GPU access..."
if command -v nvidia-smi &> /dev/null; then
    echo "✓ NVIDIA GPU detected:"
    nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv,noheader
else
    echo "⚠ Installing NVIDIA CUDA drivers for WSL2..."
    # Install CUDA keyring
    wget https://developer.download.nvidia.com/compute/cuda/repos/wsl-ubuntu/x86_64/cuda-keyring_1.1-1_all.deb
    sudo dpkg -i cuda-keyring_1.1-1_all.deb
    sudo apt-get update
    sudo apt-get -y install cuda-toolkit-12-8
    echo "✓ CUDA installed. You may need to restart WSL."
fi

# Install Miniforge (conda)
echo ""
echo "[3/7] Installing Miniforge (conda)..."
if [ ! -d "$HOME/miniforge3" ]; then
    wget -q https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh
    bash Miniforge3-Linux-x86_64.sh -b -p $HOME/miniforge3
    rm Miniforge3-Linux-x86_64.sh
    
    # Initialize conda
    $HOME/miniforge3/bin/conda init bash
    echo "✓ Miniforge installed"
else
    echo "✓ Miniforge already installed"
fi

# Source conda
source $HOME/miniforge3/etc/profile.d/conda.sh

# Navigate to fVDB directory
echo ""
echo "[4/7] Setting up fVDB directory..."
FVDB_PATH="/mnt/c/workspace/DeepSight/3DGS/fvdb/fvdb-core"
cd "$FVDB_PATH"
echo "✓ Working directory: $FVDB_PATH"

# Create conda environment
echo ""
echo "[5/7] Creating fVDB conda environment..."
if conda env list | grep -q "^fvdb "; then
    echo "⚠ fvdb environment already exists. Removing..."
    conda env remove -n fvdb -y
fi

conda env create -f env/dev_environment.yml
echo "✓ Environment created"

# Activate environment
echo ""
echo "[6/7] Activating environment and installing fVDB..."
conda activate fvdb

# Set CPM cache to speed up rebuilds
export CPM_SOURCE_CACHE=$HOME/.cache/CPM

# Build and install fVDB
echo ""
echo "Building fVDB (this may take 10-20 minutes)..."
echo "CUDA architectures will be auto-detected from available GPUs"
./build.sh install -v

echo ""
echo "[7/7] Testing installation..."
python -c "import fvdb; print('✓ fVDB imported successfully'); print('Version:', fvdb.__version__)"

echo ""
echo "============================================================================"
echo "✓ fVDB Setup Complete!"
echo "============================================================================"
echo ""
echo "To use fVDB:"
echo "  1. Start WSL: wsl"
echo "  2. Activate environment: conda activate fvdb"
echo "  3. Navigate to fVDB: cd /mnt/c/workspace/DeepSight/3DGS/fvdb/fvdb-core"
echo "  4. Test: python -c 'import fvdb; print(fvdb.__version__)'"
echo ""
echo "Your Windows files are accessible at: /mnt/c/"
echo "============================================================================"
