#!/bin/bash
# usage: bash avalon-idle-spin.sh 'GGML_CUDA_DRAFT_HEAD_SCREEN=0|' 'BASE=1|NOSPEC' 'BASE=1|-ubd 512'
# Flag A/B for Avalon idle-spin. Port 8081, card 0. Each arg: "ENV=VAL|extra flags"
M=~/models/llms/avalon; B=~/runtimes/avalon-dd02d7d97; RL=~/runtimes/rocm-10.2/lib
export LD_LIBRARY_PATH=$B:$RL:$RL/llvm/lib/x86_64-unknown-linux-gnu:$RL/llvm/lib/clang/24/lib/x86_64-unknown-linux-gnu
export HIP_VISIBLE_DEVICES=0
OUT=~/bench/hang-ab2.log
vram() { rocm-smi -d 0 --showmeminfo vram --csv 2>/dev/null | awk -F, 'NR==2{print int($3/1048576)}'; }
busy() { cat /sys/class/drm/card0/device/gpu_busy_percent; }
for V in "$@"; do
  E="${V%%|*}"; X="${V#*|}"
  SPEC="-md $M/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0"
  UB="-b 32768 -ub 32768"
  case "$X" in *NOSPEC*) SPEC=""; X="${X//NOSPEC/}";; esac
  case "$X" in *-ub*) UB="";; esac
  echo "=== env[$E] flags[$X] spec[${SPEC:+on}] $(date +%T) VRAM0=$(vram)" | tee -a $OUT
  env $E $B/llama-server -m $M/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 $UB -fa on \
    -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 $SPEC $X \
    --host 127.0.0.1 --port 8081 > ~/bench/hang-srv.log 2>&1 &
  P=$!
  for i in $(seq 120); do curl -s -m2 localhost:8081/health | grep -q '"ok"' && break; kill -0 $P 2>/dev/null || break; sleep 3; done
  echo "health ${i}x3s idle busy=$(busy)" | tee -a $OUT
  timeout 300 python3 ~/bench/idle_spin_check.py 1 2>&1 | grep -v "^END" | tee -a $OUT
  if [ "$(busy)" -ge 90 ]; then
    for t in 60 120; do sleep 60; echo "  +${t}s idle busy=$(busy)" | tee -a $OUT; done
    timeout 120 python3 ~/bench/idle_spin_check.py 0 2>&1 | grep -v "^END" | sed 's/^/  [unstick?] /' | tee -a $OUT
  fi
  kill $P; for i in $(seq 15); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -0 $P 2>/dev/null && kill -9 $P
  for i in $(seq 60); do [ "$(vram)" -lt 600 ] && break; sleep 1; done; sleep 3
done
echo "ALLDONE $(date +%T)" | tee -a $OUT
