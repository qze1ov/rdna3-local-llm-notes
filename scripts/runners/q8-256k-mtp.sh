#!/bin/bash
# Host B: Qwen3.6 Q8, 2 карты, rdna tensor + MTP n=3, окно 256K — strictcheck + иголка + VRAM. Ждёт конца RPC-теста GLM.
cd ~/bench/hc
for i in $(seq 120); do pgrep -x ggml-rpc-server >/dev/null && break; sleep 30; done
while pgrep -x ggml-rpc-server >/dev/null; do sleep 30; done
sleep 10
v(){ echo "VRAM $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))/$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 )) МБ, jct $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 )) C"; }
echo "до старта: $(v)"
M=~/models/llms/qwen3.6-35b-a3b; RD=~/llama.cpp-rdna/bin
env LD_LIBRARY_PATH=$RD GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce $RD/llama-server -dev ROCm0,ROCm1 -sm tensor -m $M/Qwen3.6-35B-A3B-Q8_0.gguf \
  -ngl 999 -c 262144 -fa on -ctk q8_0 -ctv q8_0 -ub 2048 -b 4096 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1 \
  -md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf --spec-type draft-mtp --spec-draft-n-max 3 -ctkd q8_0 -ctvd q8_0 > srv-q8-256k-mtp.log 2>&1 &
S=$!
for i in $(seq 200); do curl -s localhost:8090/health | grep -q ok && break; sleep 3; done
echo "после загрузки: $(v)"
python3 ~/bench/longcheck.py 8090 100 245
echo "после 245K: $(v)"
python3 ~/bench/needle.py 8090 8300
echo "в конце: $(v)"
grep -E "draft acceptance" srv-q8-256k-mtp.log | tail -1 | cut -c40-200
kill $S; sleep 5; kill -9 $S 2>/dev/null
echo Q8256_DONE
