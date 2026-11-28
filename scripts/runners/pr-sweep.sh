#!/bin/bash
# PR #32201 vs его база. usage: pr-sweep.sh pr|base   (Host A = base, Host B = pr). Две карты: длины делятся между ROCm0/ROCm1.
set -u
ROLE=$1; W=~/llama.cpp-pr32201-$ROLE; OUT=~/bench/pr32201; mkdir -p $OUT; cd ~/llama.cpp
log(){ echo "[$(date +%H:%M:%S)] $*"; }
git fetch -q origin master pull/32201/head:pr32201 || { log "fetch failed"; exit 1; }
PRH=$(git rev-parse pr32201); BASE=$(git merge-base pr32201 origin/master)
log "PR head $(git log -1 --format='%h %cd' --date=short $PRH), база $(git log -1 --format='%h %cd' --date=short $BASE)"
REF=$PRH; [ $ROLE = base ] && REF=$BASE
[ -d $W ] || git worktree add -q --detach $W $REF
cd $W && git checkout -q --detach $REF
log "сборка $ROLE $(git log -1 --format=%h)"
nice -n 10 cmake -S . -B build -DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1100 -DGGML_HIP_GRAPHS=ON -DGGML_HIP_NO_VMM=ON -DCMAKE_BUILD_TYPE=Release -DLLAMA_CURL=OFF -DLLAMA_BUILD_UI=OFF -DLLAMA_USE_PREBUILT_UI=OFF > $OUT/build-$ROLE.log 2>&1 \
 && nice -n 10 cmake --build build -j 24 --target llama-server llama-bench >> $OUT/build-$ROLE.log 2>&1 || { log "СБОРКА НЕ УДАЛАСЬ"; tail -15 $OUT/build-$ROLE.log; exit 1; }
log "собрано"
# ждём конца теста длинного контекста
while ! grep -q LC_DONE ~/bench/lc.txt 2>/dev/null; do sleep 20; done; sleep 10
M=$(ls ${DATA:-/mnt/data}/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf ~/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf 2>/dev/null | head -1)
B=$W/build/bin
log "VRAM до старта: $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))/$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 )) МБ"
HIP_VISIBLE_DEVICES=0,1 $B/llama-server -m $M -dev ROCm0 -ngl 999 -fa on -c 65536 -np 1 --jinja --host 127.0.0.1 --port 8081 > $OUT/srv0-$ROLE.log 2>&1 & S0=$!
HIP_VISIBLE_DEVICES=0,1 $B/llama-server -m $M -dev ROCm1 -ngl 999 -fa on -c 65536 -np 1 --jinja --host 127.0.0.1 --port 8082 > $OUT/srv1-$ROLE.log 2>&1 & S1=$!
for p in 8081 8082; do for i in $(seq 100); do curl -s localhost:$p/health | grep -q ok && break; sleep 3; done; done
run(){ port=$1; shift; for t in "$@"; do python3 ~/bench/prcheck.py $port $(( t * 1000 * 10 / 265 )); done > $OUT/part$port-$ROLE.txt; }
run 8081 7 11 15 19 23 27 31 35 39 43 47 51 55 59 63 & R0=$!
run 8082 9 13 17 21 25 29 33 37 41 45 49 53 57 61 & R1=$!
wait $R0 $R1
kill $S0 $S1; sleep 8
RES=$(cat $OUT/part8081-$ROLE.txt $OUT/part8082-$ROLE.txt | sort -t K -k1 -n | tr '\n' ' ')
log "SWEEP $ROLE ($(git log -1 --format=%h)): $RES"
NB=$(echo "$RES" | grep -o BAD | wc -l); log "BAD: $NB из 29"
log "скорость (1 карта, FA on):"
HIP_VISIBLE_DEVICES=0,1 $B/llama-bench -m $M -dev ROCm0 -ngl 99 -fa 1 -p 4096,32768 -n 128 -r 3 -o md 2>/dev/null | grep -E "pp|tg"
echo PR_DONE_$ROLE
