#!/bin/bash
# lc_reason на одном ПК. usage: lc-run.sh pc1|pc2
cd ~/bench
up(){ for i in $(seq 600); do curl -s localhost:$1/health | grep -q ok && return 0; sleep 3; done; return 1; }
v(){ echo "VRAM $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))/$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 )) МБ, jct $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 )) C"; }
stopit(){ kill $S 2>/dev/null; for i in $(seq 20); do kill -0 $S 2>/dev/null || break; sleep 1; done; kill -9 $S 2>/dev/null; sleep 8; }
if [ "$1" = pc2 ]; then
  M=~/models/llms/qwen3.6-35b-a3b; RD=~/llama.cpp-rdna/bin
  E="env LD_LIBRARY_PATH=$RD GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce $RD/llama-server -dev ROCm0,ROCm1 -sm tensor -m $M/Qwen3.6-35B-A3B-Q8_0.gguf -ngl 999 -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 4096 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1"
  echo "=== Qwen3.6 Q8, 2 карты, 256K, MTP"
  $E -c 262144 -md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf --spec-type draft-mtp --spec-draft-n-max 3 -ctkd q8_0 -ctvd q8_0 > lc-q8-256.log 2>&1 & S=$!
  up 8090; echo "-- ~120K"; python3 lc_reason.py 8090 4100; echo "-- ~240K"; python3 lc_reason.py 8090 8250; v; stopit
  echo "=== Qwen3.6 Q8, 2 карты, 512K YaRN x2, без MTP"
  $E -c 524288 --rope-scaling yarn --rope-scale 2 --yarn-orig-ctx 262144 > lc-q8-512.log 2>&1 & S=$!
  up 8090; echo "-- ~490K"; python3 lc_reason.py 8090 16900; v; stopit
else
  echo "=== Flash-Next IQ3_S, Strata, 2 карты, 256K"
  nohup ~/.local/bin/strata serve --profile launch-iq3_s-256k > lc-strata.log 2>&1 & S=$!
  up 8001; echo "-- ~120K"; python3 lc_reason.py 8001 4000 qwen3.8-flash-next-iq3_s; echo "-- ~240K"; python3 lc_reason.py 8001 7950 qwen3.8-flash-next-iq3_s; v
  for P in $S $(pgrep -f 'strata.*serve'); do kill $P 2>/dev/null; done; sleep 15; for P in $(pgrep -f 'strata.*serve'); do kill -9 $P; done; sleep 8
  echo "=== Flash-Next IQ3_S, llama.cpp rdna, 2 карты, 512K YaRN x2, ncmoe 40, без MTP"
  D=${DATA:-/mnt/data}/models/llms/qwen3.8-flash-next; B=~/llama.cpp-rdna/build/bin
  env GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce MOE_EXPERT_CACHE_MIB=8192 $B/llama-server -m $D/GSQ-RCO-IQ3_S/Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00001-of-00002.gguf \
    -dev ROCm0,ROCm1 -sm tensor -ngl 99 -ncmoe 40 -fa on -ctk q8_0 -ctv q8_0 -b 4096 -ub 2048 -t 16 -c 524288 --rope-scaling yarn --rope-scale 2 --yarn-orig-ctx 262144 \
    --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1 > lc-fn-512.log 2>&1 & S=$!
  up 8090; echo "-- ~475K"; python3 lc_reason.py 8090 16000; v; stopit
fi
echo LC_DONE
