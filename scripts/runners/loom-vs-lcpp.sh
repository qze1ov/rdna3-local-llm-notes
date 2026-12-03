#!/bin/bash
# lm-run.sh (hostA): Inkling 2 Mini — Loom vs llama.cpp Vulkan, ОБА на карте 0 (card0 / rdna://0 / Vulkan1), по очереди.
# Карта 1 не трогаем (там llm-whisper.service). В конце — возврат Q8.
H=~/bench/loom; HC=~/bench/hc; cd $H
M=~/models/llms/inkling-2-mini-loom; P=$M/Inkling-2-Mini/parameter; V=~/runtimes/llama.cpp-vulkan-b12f22d2f
log(){ echo "[$(date +%T)] $*"; }
vram0(){ echo $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 )); }
stop_pid(){ local P=$1; [ -z "$P" ] && return; kill $P 2>/dev/null; for i in $(seq 30); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -9 $P 2>/dev/null; sleep 3; }
loom_start(){
  cd $M; sudo -n prlimit --memlock=unlimited:unlimited setpriv --reuid=user --regid=user --init-groups env HOME=~ \
    setsid nohup ~/runtimes/loom-0.2.0/bin/loom-serve --model=inkling-1x256k.json "--device=rdna://0?completion_spin_ns=4294967295" --listen=0.0.0.0:8090 \
    >> $H/serve-gpu0.log 2>&1 < /dev/null &
  cd $H; sleep 3; LP=$(pgrep -x loom-serve | head -1)
  for i in $(seq 100); do curl -s -m2 localhost:8090/v1/models 2>/dev/null | grep -q '"registration":"ready"' && break; sleep 3; done
  log "loom up PID $LP memlock=$(grep -i 'locked memory' /proc/$LP/limits | awk '{print $4}') vram0=$(vram0)M"; }
loom_stop(){ stop_pid "$(pgrep -x loom-serve | head -1)"; log "loom stopped vram0=$(vram0)M"; }
lcpp_start(){
  setsid nohup env LD_LIBRARY_PATH=$V $V/llama-server -dev Vulkan1 -ngl 999 -m $P/Inkling-2-Mini-UD-Q4_K_XL.gguf \
    -c 262144 -fa on -ctk q8_0 -ctv q8_0 -md $P/dspark-Inkling-2-Mini-Q8_0.gguf --spec-type draft-dspark -ctkd q8_0 -ctvd q8_0 \
    --jinja --parallel 1 --alias inkling-2-mini-loom --host 0.0.0.0 --port 8091 > $H/lcpp.log 2>&1 < /dev/null &
  echo $! > $H/lcpp.pid
  for i in $(seq 120); do curl -s -m2 localhost:8091/health 2>/dev/null | grep -q ok && break; kill -0 $(cat $H/lcpp.pid) 2>/dev/null || break; sleep 3; done
  log "llama.cpp up=$(curl -s -m2 localhost:8091/health) vram0=$(vram0)M"; grep -iE "draft|dspark|error|failed" $H/lcpp.log | tail -3 | cut -c1-200; }
lcpp_stop(){ stop_pid "$(cat $H/lcpp.pid 2>/dev/null)"; log "llama.cpp stopped vram0=$(vram0)M"; }
cfg(){ echo "{\"name\": \"$1\", \"base_url\": \"http://127.0.0.1:$2\", \"model\": \"inkling-2-mini-loom\", \"concurrency\": 1, \"prefill_lengths\": [4096, 32768], \"temperature\": 0.6, \"require_ac\": false, \"extra_body\": {\"reasoning_effort\": \"none\", \"chat_template_kwargs\": {\"reasoning_effort\": \"none\"}}}" > $HC/configs/$1.json; }
meas(){ n=$1; port=$2; cfg $n $port
  (cd $HC && python3 bench.py run configs/$n.json --skip-cN > $H/runs-$n.log 2>&1)
  log "$n: $(grep -oE '"c1_decode": [0-9.]+|"prefill_4096": [0-9.]+|"prefill_32768": [0-9.]+|"ttft_short_ms": [0-9.]+' $H/runs-$n.log | tr '\n' ' ') $(grep -oE '"flags": \[[^]]*\]' $H/runs-$n.log | tail -1)"
  python3 $H/lm-edit.py $port $n 3 inkling-2-mini-loom 2>&1 | tail -1; }
answers(){ port=$1; tag=$2
  python3 - $port $tag <<'EOF'
import json, sys, urllib.request
port, tag = sys.argv[1], sys.argv[2]
qs = ["Сколько будет 17*23? Ответь только числом.", "Столица Австралии? Одно слово.", "Сколько дней в високосном году? Только число.",
      "Переведи на английский: «кошка спит на диване». Только перевод.", "Напиши на Python выражение, возвращающее сумму квадратов чисел от 1 до 10. Только код, одной строкой."]
for q in qs:
    b = {"model": "inkling-2-mini-loom", "messages": [{"role": "user", "content": q}], "max_tokens": 600, "temperature": 0,
         "reasoning_effort": "none", "chat_template_kwargs": {"reasoning_effort": "none"}}
    d = json.load(urllib.request.urlopen(urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", json.dumps(b).encode(), {"Content-Type": "application/json"}), timeout=300))
    print(f"ANS {tag}: {q[:30]!r} -> {(d['choices'][0]['message'].get('content') or '').strip()[:80]!r}", flush=True)
EOF
}
needle(){ port=$1; tag=$2; log "needle $tag ~128K"; python3 ~/bench/needle.py $port 4400 2>&1 | tail -4 | sed "s/^/  $tag /"; }

log "start vram0=$(vram0)M"
for r in 1 2; do
  loom_start; meas loomR$r 8090; [ $r = 1 ] && { answers 8090 loom; needle 8090 loom; }; loom_stop
  lcpp_start; meas lcppR$r 8091; [ $r = 1 ] && { answers 8091 lcpp; needle 8091 lcpp; }; lcpp_stop
done
(cd $HC && python3 bench.py show | grep -E "name|loomR|lcppR")
log "restore Q8"; bash ~/scripts/start-q8.sh | tail -1; curl -s -m5 localhost:8000/health; echo
log LM_DONE
