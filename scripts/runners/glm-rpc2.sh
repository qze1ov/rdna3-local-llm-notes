#!/bin/bash
# GLM-5.3 RPC v2: ждёт конца проверки Q8 на Host B; rpc-server через ssh -f; сначала автоподбор (--fit), потом сетка ncmoe x ts.
cd ~/bench/rdna
B=~/llama.cpp-rdna/build-rpc/bin
G=${DATA:-/mnt/data}/models/llms/glm-5.3-flash/UD-IQ2_XXS/GLM-5.3-Flash-UD-IQ2_XXS-00001-of-00004.gguf
export LD_LIBRARY_PATH=$B GGML_CUDA_MMB_RDNA3=0
while ! ssh HOST_B_USB4_IP "grep -q Q8256_DONE ~/bench/hc/q8-256k-mtp.txt"; do sleep 30; done
sleep 10
rpc_up(){ ssh HOST_B_USB4_IP "pkill -x ggml-rpc-server; sleep 3"; ssh -f HOST_B_USB4_IP "cd ~/llama.cpp-rdna/build-rpc/bin && LD_LIBRARY_PATH=. GGML_CUDA_MMB_RDNA3=0 nohup ./ggml-rpc-server --host HOST_B_USB4_IP --port 50052 -d ROCm0,ROCm1 -c > ~/bench/rdna/rpc-server.log 2>&1 < /dev/null &"; sleep 6; }
vram(){ echo "VRAM Host A $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))/$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 )); Host B $(ssh HOST_B_USB4_IP 'echo $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))/$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 ))') МБ; ОЗУ Host A $(free -g | awk 'NR==2{print $3}') ГБ"; }
try(){ tag=$1; shift
  rpc_up
  echo "== $tag: $*"
  $B/llama-server -m $G --rpc HOST_B_USB4_IP:50052 -fa on -ctk q8_0 -ctv q8_0 -b 2048 -ub 512 -t 16 -c 65536 --jinja --reasoning-budget 0 \
     --host 127.0.0.1 --port 8090 --parallel 1 "$@" > srv-glm-$tag.log 2>&1 &
  S=$!
  ok=0; for i in $(seq 600); do curl -s localhost:8090/health | grep -q ok && { ok=1; break; }; kill -0 $S 2>/dev/null || break; sleep 3; done
  if [ $ok = 1 ]; then
    vram; grep -iE "fit|offloaded|n_cpu_moe|ncmoe" srv-glm-$tag.log | tail -4 | cut -c1-200
    timeout 2400 python3 strata_speed.py 8090 2>&1 | grep -E "код|чат|16K|53K"
    vram
  else
    grep -E " E " srv-glm-$tag.log | head -2 | cut -c1-180
  fi
  kill $S 2>/dev/null; sleep 3; kill -9 $S 2>/dev/null; wait $S 2>/dev/null; sleep 5
  return $((1-ok))
}
try fit-auto -fit on || \
for nc in 20 26 32 40; do
  for ts in "1,1,0.9,0.9" "1.1,1,0.8,0.9" "1,1,1,1"; do
    try nc$nc-ts$ts -ngl 999 -ncmoe $nc -sm layer -ts $ts && break 2
  done
done
ssh HOST_B_USB4_IP "pkill -x ggml-rpc-server"
echo GLMRPC2_DONE
