#!/bin/bash
# Host A: параллельные запросы. A) 2 инстанса IQ4_XS (Vulkan+MTP, по карте); B) Q8 на 2 картах rdna tensor+MTP; C) Q8 rdna tensor без MTP.
cd ~/bench/hc
M=${DATA:-/mnt/data}/models/llms/qwen3.6-35b-a3b
MTPF=$(ls $M/mtp/*MTP*Q8*.gguf $M/*MTP*Q8*.gguf 2>/dev/null | head -1); echo "MTP: $MTPF"
MTP="-md $MTPF --spec-type draft-mtp --spec-draft-n-max 3 -ctkd q8_0 -ctvd q8_0"
VK=~/llama.cpp-vulkan/bin; [ -x $VK/llama-server ] || VK=~/llama.cpp-vulkan/build/bin
RD=~/llama.cpp-rdna/build/bin
C="-fa on -ctk q8_0 -ctv q8_0 --jinja --reasoning-budget 0 --host 127.0.0.1"
up(){ for p in "$@"; do for i in $(seq 200); do curl -s localhost:$p/health | grep -q ok && break; sleep 3; done; done; }
down(){ for p in $PIDS; do kill $p; done; sleep 3; for p in $PIDS; do kill -9 $p 2>/dev/null; done; sleep 8; PIDS=""; }
vkdev=$(LD_LIBRARY_PATH=$VK $VK/llama-server --list-devices 2>&1 | grep -E "^ *Vulkan[0-9]" | grep -i 7900 | awk -F: '{print $1}' | tr -d ' ' | tr '\n' ' '); echo "Vulkan-карты: $vkdev"
set -- $vkdev; D0=$1; D1=$2
echo "== A: 2 x IQ4_XS (по 2 слота, 64K на слот)"
LD_LIBRARY_PATH=$VK $VK/llama-server -dev $D0 -m $M/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf -ngl 999 -c 131072 --parallel 2 --port 8091 $C $MTP > conc-a0.log 2>&1 & PIDS="$!"
LD_LIBRARY_PATH=$VK $VK/llama-server -dev $D1 -m $M/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf -ngl 999 -c 131072 --parallel 2 --port 8092 $C $MTP > conc-a1.log 2>&1 & PIDS="$PIDS $!"
up 8091 8092
python3 conc.py 2xIQ4 http://127.0.0.1:8091,http://127.0.0.1:8092 1 2 4
down
for v in mtp nomtp; do
  X=$MTP; [ $v = nomtp ] && X=""
  echo "== Q8 rdna tensor ($v), 4 слота, 64K на слот"
  env GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce $RD/llama-server -dev ROCm0,ROCm1 -sm tensor -m $M/Qwen3.6-35B-A3B-Q8_0.gguf -ngl 999 -c 262144 --parallel 4 --port 8091 -ub 2048 -b 4096 $C $X > conc-q8-$v.log 2>&1 & PIDS="$!"
  up 8091
  python3 conc.py Q8-$v http://127.0.0.1:8091 1 2 4
  down
done
echo CONC_DONE
