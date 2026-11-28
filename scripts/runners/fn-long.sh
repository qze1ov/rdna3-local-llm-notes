#!/bin/bash
# Flash-Next IQ3_S, rdna-boosts, 2 карты tensor. usage: fn-long.sh <tag> <ctx> <yarn_scale> <needle_items> "<longcheck K list>" <mtp:0|1> <ncmoe list...>
cd ~/bench/rdna
TAG=$1; CTX=$2; YS=$3; NI=$4; LC=$5; MTPON=$6; shift 6
B=~/llama.cpp-rdna/bin; [ -x $B/llama-server ] || B=~/llama.cpp-rdna/build/bin
for D in ${DATA:-/mnt/data}/models/llms/qwen3.8-flash-next ~/models/llms/qwen3.8-flash-next; do [ -d $D ] && break; done
M=$D/GSQ-RCO-IQ3_S/Qwen3.8-Flash-Next-GSQ-RCO-IQ3_S-00001-of-00002.gguf
MTP=$D/mtp/mtp-Qwen3.8-Flash-Next-Q8_0.gguf
export LD_LIBRARY_PATH=$B GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce MOE_EXPERT_CACHE_MIB=8192
EXTRA=""
[ $MTPON = 1 ] && EXTRA="-md $MTP -ctkd q8_0 -ctvd q8_0 --spec-type draft-mtp-adaptive,ngram-mod --spec-ngram-mod-n-match 45 --spec-draft-n-max 7"
try(){ nc=$1; shift
  echo "-- пробую ncmoe $nc $*"
  $B/llama-server -m $M -dev ROCm0,ROCm1 -sm tensor -ngl 99 -ncmoe $nc -fa on -ctk q8_0 -ctv q8_0 -b 4096 -ub 2048 -t 16 \
    -c $CTX --rope-scaling yarn --rope-scale $YS --yarn-orig-ctx 262144 --jinja --reasoning-budget 0 \
    --host 127.0.0.1 --port 8090 --parallel 1 $EXTRA "$@" > srv-$TAG.log 2>&1 &
  SRV=$!
  for i in $(seq 400); do curl -s localhost:8090/health | grep -q ok && return 0; kill -0 $SRV 2>/dev/null || break; sleep 3; done
  echo "   не встал:"; grep -E " E |rror|PINNED|memory" srv-$TAG.log | tail -3 | cut -c1-200; kill $SRV 2>/dev/null; wait $SRV 2>/dev/null; sleep 8; return 1
}
stop(){ kill $SRV 2>/dev/null; for i in $(seq 20); do kill -0 $SRV 2>/dev/null || break; sleep 1; done; kill -9 $SRV 2>/dev/null; wait $SRV 2>/dev/null; sleep 5; }
vram(){ echo "VRAM $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))/$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 )) МБ; ОЗУ $(free -g | awk 'NR==2{print $3"/"$2}') ГБ; jct $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 )) C"; }
up=0
for nc in "$@"; do try $nc && { up=1; break; }; done
[ $up = 0 ] && { try ${@: -1} --host-experts pool && up=1; }
[ $up = 0 ] && { echo "$TAG: не запустилось"; echo ${TAG}_DONE; exit 1; }
echo "== $TAG запущено: $(ps -o args= -p $SRV | grep -oE 'ncmoe [0-9]+|host-experts pool|draft-mtp[a-z,-]*' | tr '\n' ' ')"; vram
if [ -f strata_speed.py ] && [ $MTPON = 1 ]; then echo "-- strata_speed (код/чат/16K/53K/100K)"; timeout 3600 python3 strata_speed.py 8090; vram; fi
python3 ~/bench/longcheck.py 8090 $LC; vram
sed 's/timeout=2400/timeout=10800/' ~/bench/needle.py > ~/bench/needle-long.py
python3 ~/bench/needle-long.py 8090 $NI; vram
grep -iE "draft acceptance|accept" srv-$TAG.log | tail -2 | cut -c1-200
stop
echo ${TAG}_DONE
