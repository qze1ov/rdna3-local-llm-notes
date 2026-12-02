#!/bin/bash
# Build Avalon (freriadoc/Avalon) against the ROCm 10.2 TheRock tarball in $HOME/runtimes/rocm-10.2.
# Run inside the Avalon checkout. Without -isystem <rocm>/include the system /usr/include/hip headers win
# and the build fails with "use of undeclared identifier '__ocml_exp10_f32'" (amd_hip_bf16.h).
set -e
cmake -B build -DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1100 -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=$HOME/runtimes/rocm-10.2 -DCMAKE_C_COMPILER=$HOME/runtimes/rocm-10.2/bin/amdclang -DCMAKE_CXX_COMPILER=$HOME/runtimes/rocm-10.2/bin/amdclang++ -DCMAKE_HIP_COMPILER=$HOME/runtimes/rocm-10.2/lib/llvm/bin/clang++ "-DCMAKE_HIP_FLAGS=-isystem $HOME/runtimes/rocm-10.2/include" -DLLAMA_CURL=OFF -DLLAMA_BUILD_UI=OFF -DLLAMA_USE_PREBUILT_UI=OFF
cmake --build build -j32 --target llama-server
echo BUILD_DONE
