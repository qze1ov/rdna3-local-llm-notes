#!/bin/bash
# Проверка одного коммита на этом ПК: сборка в ~/llama.cpp-bisect, 2 карты x 10 длин, рассуждения выкл, стоп на первом BAD.
# usage: test-commit.sh <commit>   -> последняя строка: RESULT <commit> GOOD|BAD|BUILDFAIL <детали>
C=$1; W=~/llama.cpp-bisect; OUT=~/bench/bisect; mkdir -p $OUT
cd ~/llama.cpp
[ -d $W ] || git worktree add -q --detach $W $C
cd $W && git checkout -q -f --detach $C || { echo "RESULT $C BUILDFAIL checkout"; exit; }
cmake -S . -B build -DGGML_HIP=ON -DAMDGPU_TARGETS=gfx1100 -DGGML_HIP_GRAPHS=ON -DGGML_HIP_NO_VMM=ON -DCMAKE_BUILD_TYPE=Release \
  -DLLAMA_CURL=OFF -DLLAMA_BUILD_UI=OFF -DLLAMA_USE_PREBUILT_UI=OFF > $OUT/build-$C.log 2>&1 && \
  nice -n 5 cmake --build build -j 28 --target llama-server >> $OUT/build-$C.log 2>&1 || { echo "RESULT $C BUILDFAIL $(grep -m1 -E 'error' $OUT/build-$C.log | cut -c1-120)"; exit; }
B=$W/build/bin
M=$(ls ${DATA:-/mnt/data}/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf ~/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf 2>/dev/null | head -1)
for d in 0 1; do HIP_VISIBLE_DEVICES=0,1 $B/llama-server -m $M -dev ROCm$d -ngl 999 -fa on -c 65536 -np 1 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 810$d > $OUT/srv$d.log 2>&1 & echo $! > $OUT/srv$d.pid; done
for d in 0 1; do for i in $(seq 100); do curl -s localhost:810$d/health | grep -q ok && break; sleep 3; done; done
rm -f $OUT/bad.flag
worker(){ d=$1; shift; for t in "$@"; do [ -f $OUT/bad.flag ] && break
  r=$(DUMP=$OUT/dump-$C-gpu$d-${t}K.txt python3 ~/bench/prcheck.py 810$d $(( t * 1000 * 10 / 265 )))
  echo "gpu$d $r" >> $OUT/res-$C.txt
  case "$r" in *BAD*) echo "gpu$d $r" > $OUT/bad.flag;; esac; done; }
rm -f $OUT/res-$C.txt
worker 0 19 27 33 41 23 31 37 15 29 35 & W0=$!
worker 1 33 23 35 29 37 19 31 41 27 15 & W1=$!
wait $W0 $W1
for d in 0 1; do kill $(cat $OUT/srv$d.pid) 2>/dev/null; done; sleep 6
N=$(wc -l < $OUT/res-$C.txt)
if [ -f $OUT/bad.flag ]; then echo "RESULT $C BAD $(cat $OUT/bad.flag) (после $N проверок)"; else echo "RESULT $C GOOD ($N проверок без мусора)"; fi
