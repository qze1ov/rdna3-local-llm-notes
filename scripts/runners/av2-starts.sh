#!/bin/bash
# av2-starts.sh (Host A): копия Avalon с Host B по USB4, затем 10 холодных стартов на 2 картах (-lv 4) — ловим зависание.
L=$HOME/bench/av2s; mkdir -p $L; cd $L
D=$DATA/models/llms/avalon
mkdir -p $D ~/Avalon
rsync -a user@$HOST_B_USB4_IP:models/llms/avalon/ $D/ && echo "model copied $(du -sh $D | cut -f1)"
rsync -a --exclude .git user@$HOST_B_USB4_IP:Avalon/build ~/Avalon/ && echo "build copied"
B=~/Avalon/build/bin
LD_LIBRARY_PATH= ldd $B/llama-server | grep -c "not found"
for i in $(seq 1 10); do
  t0=$(date +%s)
  env HIP_VISIBLE_DEVICES=0,1 $B/llama-server -m $D/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 -b 32768 -ub 32768 -fa on -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 -md $D/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0 --host 127.0.0.1 --port 8091 -lv 4 > start-$i.log 2>&1 &
  P=$!; ok=0
  for s in $(seq 1 100); do curl -s -m2 localhost:8091/health 2>/dev/null | grep -q '"ok"' && { ok=1; break; }; kill -0 $P 2>/dev/null || break; sleep 3; done
  dt=$(( $(date +%s) - t0 ))
  if [ $ok = 1 ]; then
    r=$(curl -s -m120 localhost:8091/v1/chat/completions -H 'Content-Type: application/json' -d '{"messages":[{"role":"user","content":"Назови столицу Франции одним словом."}],"max_tokens":20,"temperature":0}' | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['choices'][0]['message']['content'].strip()[:30], round(d['timings']['predicted_per_second'],1))" 2>&1)
    echo "start $i: OK за ${dt}s | $r"
  else
    alive=$(kill -0 $P 2>/dev/null && echo alive || echo dead)
    echo "start $i: НЕ СТАРТОВАЛ за ${dt}s ($alive) | $(tail -2 start-$i.log | cut -c1-150 | tr '\n' ' ')"
    [ $alive = alive ] && { cat /proc/$P/wchan; echo; top -b -n1 -H -p $P | sed -n 8,11p; cat /sys/class/drm/card0/device/gpu_busy_percent /sys/class/drm/card1/device/gpu_busy_percent; }
  fi
  kill $P 2>/dev/null; for s in $(seq 20); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -9 $P 2>/dev/null
  for s in $(seq 30); do v=$(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 )); [ $v -lt 600 ] && break; sleep 1; done
  sync; echo 3 | sudo -n tee /proc/sys/vm/drop_caches >/dev/null 2>&1   # холодный кэш, если есть sudo без пароля
  sleep 5
done
echo AV2_STARTS_DONE
