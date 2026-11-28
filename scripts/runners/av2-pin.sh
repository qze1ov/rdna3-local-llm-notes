#!/bin/bash
# av2-pin.sh: 20 холодных стартов Avalon на 2 картах с GGML_CUDA_MOE_PIN=0 (обход из issue #3/#55), -lv 4
L=$HOME/bench/av2pin; mkdir -p $L; cd $L
D=$DATA/models/llms/avalon; [ -d $D ] || D=$HOME/models/llms/avalon
B=$HOME/Avalon/build/bin
hang=0; okc=0
for i in $(seq 1 20); do
  t0=$(date +%s)
  env HIP_VISIBLE_DEVICES=0,1 GGML_CUDA_MOE_PIN=0 $B/llama-server -m $D/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 -b 32768 -ub 32768 -fa on -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 -md $D/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0 --host 127.0.0.1 --port 8091 -lv 4 > start-$i.log 2>&1 &
  P=$!; ok=0
  for s in $(seq 1 60); do curl -s -m2 localhost:8091/health 2>/dev/null | grep -q '"ok"' && { ok=1; break; }; kill -0 $P 2>/dev/null || break; sleep 3; done
  dt=$(( $(date +%s) - t0 ))
  if [ $ok = 1 ]; then
    okc=$((okc+1))
    r=$(curl -s -m120 localhost:8091/v1/chat/completions -H 'Content-Type: application/json' -d '{"messages":[{"role":"user","content":"Name the capital of France in one word."}],"max_tokens":20,"temperature":0}' | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['choices'][0]['message']['content'].strip()[:20], round(d['timings']['predicted_per_second'],1))" 2>&1)
    echo "start $i: OK ${dt}s | $r"
  else
    hang=$((hang+1)); alive=$(kill -0 $P 2>/dev/null && echo alive || echo dead)
    echo "start $i: HANG ${dt}s ($alive) | give_back_CUDA1=$(grep -c 'CUDA1 give back' start-$i.log) | $(tail -1 start-$i.log | cut -c1-120)"
  fi
  kill $P 2>/dev/null; for s in $(seq 20); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -9 $P 2>/dev/null
  for s in $(seq 30); do v=$(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 )); [ $v -lt 600 ] && break; sleep 1; done
  sleep 5
done
grep -m1 -iE "pin" start-1.log | cut -c1-160
echo "TOTAL PIN=0: OK $okc, HANG $hang"
echo AV2_PIN_DONE
