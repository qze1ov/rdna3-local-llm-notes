#!/bin/bash
# Avalon on 2 cards: repeated cold loads, 120 s timeout each; records whether /health came up and the
# compute queue count per GPU (kfd gpuid:type). e58be908d default vs GPU_MAX_HW_QUEUES=8 vs dd02d7d97. Freeing the cards first is up to you.
cd ~/bench; M=~/models/llms/avalon; RL=~/runtimes/rocm-10.2/lib; OUT=avalon-2gpu-loads.out
run() { B=$1; TAG=$2; shift 2
 env LD_LIBRARY_PATH=$B:$RL:$RL/llvm/lib/x86_64-unknown-linux-gnu:$RL/llvm/lib/clang/24/lib/x86_64-unknown-linux-gnu HIP_VISIBLE_DEVICES=0,1 "$@" $B/llama-server \
 -m $M/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 -b 32768 -ub 32768 -fa on -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 \
 -md $M/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0 --host 127.0.0.1 --port 8011 > avalon-2gpu-load-$TAG.log 2>&1 &
 P=$!; ok=0; for i in $(seq 60); do curl -s -m2 localhost:8011/health | grep -q ok && { ok=1; break; }; sleep 2; done
 q=$(for t in /sys/class/kfd/kfd/proc/$P/queues/*; do echo "$(cat $t/gpuid):$(cat $t/type)"; done | sort | uniq -c | tr -s " \n" " ")
 echo "$TAG ok=$ok t=$((i*2))s queues=[$q]" >> $OUT
 kill $P; sleep 8; kill -9 $P 2>/dev/null; sleep 3; }
NEW=~/runtimes/avalon-e58be908d; OLD=~/runtimes/avalon-dd02d7d97
for n in 1 2 3 4; do run $NEW new-def-$n; run $NEW new-q8-$n GPU_MAX_HW_QUEUES=8; run $OLD old-def-$n; done
systemctl --user start llm-avalon; systemctl --user start llm-iq4; echo ALL_DONE >> $OUT
