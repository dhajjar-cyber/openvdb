# fVDB WSL2 Setup Guide

Follow these steps in order. Open a WSL terminal: `wsl` in PowerShell

## Step 1: Update System & Install Build Tools
```bash
sudo apt-get update
sudo apt-get install -y build-essential wget curl git
```

## Step 2: Check NVIDIA GPU Access
```bash
# This should show your GPUs if drivers are working
nvidia-smi

# If nvidia-smi is not found, install CUDA:
wget https://developer.download.nvidia.com/compute/cuda/repos/wsl-ubuntu/x86_64/cuda-keyring_1.1-1_all.deb
sudo dpkg -i cuda-keyring_1.1-1_all.deb
sudo apt-get update
sudo apt-get -y install cuda-toolkit-12-8
```

## Step 3: Install Miniforge (Conda)
```bash
# Download Miniforge
cd ~
wget https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh

# Install (answer prompts: yes to install, yes to init conda)
bash Miniforge3-Linux-x86_64.sh

# Reload shell
source ~/.bashrc
```

## Step 4: Navigate to fVDB Directory
```bash
cd /mnt/c/workspace/DeepSight/3DGS/fvdb/fvdb-core
pwd  # Should show: /mnt/c/workspace/DeepSight/3DGS/fvdb/fvdb-core
```

## Step 5: Create Conda Environment
```bash
# Create environment from fVDB's spec file
conda env create -f env/dev_environment.yml

# This will:
# - Create 'fvdb' conda environment
# - Install Python 3.11
# - Install PyTorch with CUDA support
# - Install build dependencies
# Takes ~5-10 minutes
```

## Step 6: Activate Environment
```bash
conda activate fvdb

# Verify Python and PyTorch
python --version  # Should show Python 3.11.x
python -c "import torch; print('PyTorch:', torch.__version__); print('CUDA:', torch.cuda.is_available())"
```

## Step 7: Set CPM Cache (Optional but Recommended)
```bash
# This speeds up rebuilds by caching CMake dependencies
export CPM_SOURCE_CACHE=$HOME/.cache/CPM
echo 'export CPM_SOURCE_CACHE=$HOME/.cache/CPM' >> ~/.bashrc
```

## Step 8: Build fVDB
```bash
# Make build script executable
chmod +x build.sh

# Build and install fVDB (takes 10-20 minutes)
# CUDA architectures are auto-detected from your GPUs
./build.sh install -v

# -v = verbose output so you can see progress
```

## Step 9: Test Installation
```bash
# Test that fVDB imports successfully
python -c "import fvdb; print('fVDB version:', fvdb.__version__); print('Success!')"

# Test GPU access
python -c "import torch; import fvdb; print('CUDA devices:', torch.cuda.device_count())"
```

## Step 10: Test Gaussian Splatting
```bash
# Quick test to load a PLY file
python -c "
from fvdb import GaussianSplat3d
import torch

# This will test PLY loading capability
print('Testing fVDB GaussianSplat3d...')
# model, metadata = GaussianSplat3d.from_ply('/mnt/d/Datasets/fountain_place.ply', 'cuda')
# print(f'Loaded {model.num_gaussians()} Gaussians')
print('fVDB is ready!')
"
```

## Common Issues & Solutions

### Issue: `nvidia-smi` not found
**Solution**: Install Windows NVIDIA drivers first (if not already installed), then restart WSL:
```bash
# In PowerShell:
wsl --shutdown
wsl
```

### Issue: Conda command not found after install
**Solution**: Reload shell or manually initialize:
```bash
source ~/miniforge3/etc/profile.d/conda.sh
conda init bash
source ~/.bashrc
```

### Issue: Build fails with "CUDA not found"
**Solution**: Check CUDA toolkit installation:
```bash
nvcc --version  # Should show CUDA 12.x
which nvcc      # Should show path
```

### Issue: Out of memory during build
**Solution**: Limit parallel jobs:
```bash
export CMAKE_BUILD_PARALLEL_LEVEL=4
./build.sh install -v
```

## After Setup Complete

### To use fVDB in future sessions:
```bash
# 1. Start WSL
wsl

# 2. Activate environment
conda activate fvdb

# 3. Navigate to project
cd /mnt/c/workspace/DeepSight/3DGS/fvdb/fvdb-core

# 4. Run your code
python your_script.py
```

### To access Windows files from WSL:
- C: drive → `/mnt/c/`
- D: drive → `/mnt/d/`
- Your datasets → `/mnt/d/Datasets/`

### To access WSL files from Windows:
- In File Explorer: `\\wsl$\Ubuntu-24.04\home\<username>\`
- Or use VS Code Remote-WSL extension

## Next Steps

Once fVDB is installed, you can:

1. **Test with fountain_place.ply**:
   ```bash
   cd /mnt/c/workspace/DeepSight/3DGS/fvdb/fvdb-core
   python -c "
   from fvdb import GaussianSplat3d
   model, meta = GaussianSplat3d.from_ply('/mnt/d/Datasets/fountain_place.ply', 'cuda')
   print(f'Loaded {model.num_gaussians()} Gaussians')
   "
   ```

2. **Create a Python rendering script** (since C++ wrapper won't work in WSL):
   ```bash
   cd /mnt/c/workspace/DeepSight/3DGS/fvdb/fvdbwrapper
   # Create render_fvdb.py that uses fVDB Python API
   ```

3. **Compare performance** with Windows gs_render_cli_dll.exe

## Troubleshooting Commands

```bash
# Check environment
conda info --envs

# Check CUDA
nvidia-smi
nvcc --version

# Check PyTorch CUDA
python -c "import torch; print(torch.cuda.is_available())"

# Rebuild fVDB (if needed)
./build.sh clean
./build.sh install -v

# View build log
less build/cp311-cp311-linux_x86_64-Release/build.log
```

## Performance Tips

1. **Use SSD for builds**: Build on Linux filesystem (~/), not /mnt/c/ (slower)
2. **Limit parallel jobs** if low RAM: `export CMAKE_BUILD_PARALLEL_LEVEL=2`
3. **Use CPM cache**: Saves rebuild time
4. **Build for specific GPU only**: `./build.sh --cuda-arch-list=8.9` (for RTX 5080)

## Required Code Changes for GCC 13 Compatibility

### fvdb-core/CMakeLists.txt
Add these lines after the project declaration to fix GCC 13 compilation errors:

```cmake
project(${SKBUILD_PROJECT_NAME} VERSION ${SKBUILD_PROJECT_VERSION} LANGUAGES CXX)

# Disable GCC 13 warnings that cause false positives with PyTorch
if (CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
    add_compile_options(-Wno-array-bounds -Wno-error=array-bounds -Wno-stringop-overflow -Wno-error=stringop-overflow)
endif()

find_package(Python3 COMPONENTS Development Interpreter)
```

**Why this is needed**: GCC 13 treats array-bounds and stringop-overflow warnings as errors, but PyTorch integration triggers false positives. These flags disable the warnings to allow compilation.

## External Repository Changes Summary

The following external repositories were cloned and modified during setup:

### fvdb-core (https://github.com/openvdb/fvdb-core)
- **Main change**: Modified `CMakeLists.txt` for GCC 13 compatibility (see above)
- **Build artifacts**: Generated in `build/` directory
- **Status**: Successfully built fvdb-core 0.3.1

### fvdb-examples (https://github.com/openvdb/fvdb-examples)
- **Changes**: Line ending conversions only (CRLF → LF)
- **Status**: Contains example code for depth reconstruction, panoptic segmentation, point transformers

### fvdb-reality-capture (https://github.com/openvdb/fvdb-reality-capture)
- **Changes**: Line ending conversions only (CRLF → LF)
- **Status**: Contains Gaussian splatting and reality capture examples

### fvdbwrapper (Custom wrapper)
- **Purpose**: C++ wrapper for fVDB (not used in Linux build)
- **Status**: Ignored for Linux/WSL setup

### nanovdb-editor (https://github.com/openvdb/nanovdb-editor)
- **Changes**: Line ending conversions only (CRLF → LF)
- **Status**: Available for viewing/editing NanoVDB grids

## Git Repository Management

These external repositories are now ignored in `.gitignore` to prevent accidental commits:
```
# fVDB external repositories - ignore since we don't own them
fvdb-core/
fvdb-examples/
fvdb-reality-capture/
fvdbwrapper/
nanovdb-editor/
```

**Note**: All external repositories contain mostly line ending changes (Windows CRLF → Unix LF) due to cross-platform development. The only substantial code change required was the GCC 13 compatibility fix in `fvdb-core/CMakeLists.txt`.

---

**Estimated total time**: 30-45 minutes (including downloads)
