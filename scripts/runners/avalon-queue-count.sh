#!/bin/bash
# queue count: base vs HEAD_SCREEN=0 vs GPU_MAX_HW_QUEUES=5, port 8081, card 0
M=~/models/llms/avalon; B=~/runtimes/avalon-dd02d7d97; RL=~/runtimes/rocm-10.2/lib
export LD_LIBRARY_PATH=$B:$RL:$RL/llvm/lib/x86_64-unknown-linux-gnu:$RL/llvm/lib/clang/24/lib/x86_64-unknown-linux-gnu
export HIP_VISIBLE_DEVICES=0
OUT=~/bench/hang-q.log
vram() { rocm-smi -d 0 --showmeminfo vram --csv 2>/dev/null | awk -F, 'NR==2{print int($3/1048576)}'; }
q() { c=0; for f in /sys/class/kfd/kfd/proc/$1/queues/*/type; do [ "$(cat $f)" = 0 ] && c=$((c+1)); done; echo "compute_q=$c busy=$(cat /sys/class/drm/card0/device/gpu_busy_percent) P=$(($(cat /sys/class/hwmon/hwmon7/power1_average)/1000000))W"; }
sed -i 's#localhost:8001#localhost:8081#' ~/bench/idle_spin_check.py
for E in "BASE=1" "GGML_CUDA_DRAFT_HEAD_SCREEN=0" "GPU_MAX_HW_QUEUES=5"; do
  env $E $B/llama-server -m $M/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 -b 32768 -ub 32768 -fa on \
    -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 \
    -md $M/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0 \
    --host 127.0.0.1 --port 8081 > ~/bench/hang-srv.log 2>&1 &
  P=$!
  for i in $(seq 120); do curl -s -m2 localhost:8081/health | grep -q '"ok"' && break; sleep 3; done
  sleep 20; echo "=== $E | after load+20s: $(q $P)" | tee -a $OUT
  timeout 200 python3 ~/bench/idle_spin_check.py 0 >/dev/null 2>&1; echo "    after gen1024 +20s: $(q $P)" | tee -a $OUT
  timeout 200 python3 ~/bench/idle_spin_check.py 1 >/dev/null 2>&1; echo "    after 5K prompt +20s: $(q $P)" | tee -a $OUT
  kill $P; for i in $(seq 15); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -0 $P 2>/dev/null && kill -9 $P
  for i in $(seq 60); do [ "$(vram)" -lt 600 ] && break; sleep 1; done; sleep 3
done
sed -i 's#localhost:8081#localhost:8001#' ~/bench/idle_spin_check.py
systemctl --user start llm-avalon
echo "ALLDONE $(date +%T)" | tee -a $OUT
