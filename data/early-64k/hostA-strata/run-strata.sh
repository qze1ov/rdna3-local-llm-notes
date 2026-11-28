#!/bin/bash
# Автономный прогон Strata на hostA: запуск Flash-Next IQ3_S (обе карты, 128K), тесты, остановка, итог в results.txt.
export PATH=$HOME/.local/bin:$PATH
D=~/bench/strata; RES=$D/results.txt; PORT=8081; cd ~/bench
MP=/mnt/data/models/llms/qwen3.8-flash-next/GSQ-RCO-IQ3_S
vr(){ echo $(( $(cat /sys/class/drm/card$1/device/mem_info_vram_used)/1048576 )); }
tj(){ local m=0 t; for c in 0 1; do t=$(( $(cat /sys/class/drm/card$c/device/hwmon/hwmon*/temp2_input)/1000 )); [ $t -gt $m ] && m=$t; done; echo $m; }
ram(){ free -m | awk '/Mem:/{print $3}'; }
res(){ echo "$*" | tee -a $RES; }
cool(){ [ "$(tj)" -ge 95 ] && { res "  (пауза: junction $(tj)°C)"; while [ "$(tj)" -ge 85 ]; do sleep 20; done; }; }
hdr(){ local h=(); [ -n "$STRATA_KEY" ] && h=(-H "Authorization: Bearer $STRATA_KEY"); curl -s -m 10 "${h[@]}" "$@"; }
finish(){ strata launch --stop >> $D/launch.log 2>&1; sleep 10
  res "VRAM после остановки: $(vr 0)/$(vr 1) МБ"; res "=== STRATA конец $(date '+%F %T') ==="; exit 0; }
mkdir -p $D; [ -s $RES ] && cp $RES $D/results-1card.txt; : > $RES
res "=== STRATA старт $(date '+%F %T') — Flash-Next GSQ-RCO IQ3_S, 128K, --gpu 0,1 (обе карты), драфтинг auto ==="
res "до старта: VRAM $(vr 0)/$(vr 1) МБ, RAM занято $(ram) МБ, лимит мощности $(cat /sys/class/drm/card0/device/hwmon/hwmon*/power1_cap | head -c3)/$(cat /sys/class/drm/card1/device/hwmon/hwmon*/power1_cap | head -c3) Вт"
R0=$(ram); T0=$(date +%s)
strata launch --model-path $MP --model iq3_s --gpu 0,1 --context 128k --vision off --tune skip \
  --access local --port $PORT --yes --no-tui > $D/launch.log 2>&1 < /dev/null &
LP=$!
# ждём API до 75 мин (докачка движка/драфтера, подготовка); launch с --no-tui может вернуться раньше — это нормально
for i in $(seq 450); do code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 localhost:$PORT/v1/models); [ "$code" = 200 -o "$code" = 401 ] && break
  if ! kill -0 $LP 2>/dev/null && [ -z "$LDONE" ]; then LDONE=1; res "strata launch вернулся через $(( $(date +%s)-T0 )) с"; fi
  [ -n "$LDONE" ] && [ $i -gt 30 ] && ! pgrep -u $USER -f "[s]trata" >/dev/null && break; sleep 10; done
res "хвост лога запуска:"; grep -vE "Downloading .*… [0-9.]+ of|… [0-9]+%" $D/launch.log | tail -8 | sed 's/^/    /' | tee -a $RES
if [ "$code" = 401 ]; then export STRATA_KEY=$(strata launch --show-key 2>/dev/null | grep -oE '[A-Za-z0-9_.-]{24,}' | tail -1); fi
export STRATA_MODEL=$(hdr localhost:$PORT/v1/models | python3 -c 'import sys,json; print(json.load(sys.stdin)["data"][0]["id"])' 2>/dev/null)
if [ -z "$STRATA_MODEL" ]; then res "СЕРВЕР НЕ ПОДНЯЛСЯ (http=$code)"; tail -30 $D/launch.log >> $RES; finish; fi
res "сервер поднялся: model=$STRATA_MODEL, ключ $([ -n "$STRATA_KEY" ] && echo есть || echo не нужен), загрузка $(( $(date +%s)-T0 )) с"
res "после загрузки: VRAM $(vr 0)/$(vr 1) МБ, RAM +$(( $(ram)-R0 )) МБ"
export PYTHONPATH=$D   # sitecustomize: ключ + model + approx timings
cool; res "--- строгая проверка (16K/53K, без кэша):"
timeout 3600 python3 gsqcheck.py $PORT 600 1900 2>&1 | grep -E "^short|^prompt=|^items=" | cut -c1-200 | sed 's/^/  /' | tee -a $RES
cool; res "--- скорость (stream):"; timeout 3600 python3 $D/strata_speed.py $PORT 2>&1 | tee -a $RES
res "  VRAM $(vr 0)/$(vr 1) МБ, RAM +$(( $(ram)-R0 )) МБ, junction $(tj)°C"
cool; res "--- иголка ~122K (3 факта на 10/50/90%):"
timeout 5400 python3 needle.py $PORT 4300 2>&1 | cut -c1-200 | sed 's/^/  /' | tee -a $RES
res "  VRAM после 122K: $(vr 0)/$(vr 1) МБ, RAM +$(( $(ram)-R0 )) МБ, junction $(tj)°C"
cool; res "--- инструменты (tooltest, 2 прогона):"
timeout 1800 python3 tooltest.py $PORT 2 2>&1 | cut -c1-200 | sed 's/^/  /' | tee -a $RES
res "--- из лога движка (скорость/кэш экспертов):"; grep -iE "tok/s|tokens/s|hit|cache|split|gpu" ~/.local/state/strata/launch/*.engine.log 2>/dev/null | tail -15 | cut -c1-200 | sed "s/^/  /" | tee -a $RES
res "--- strata status:"; strata launch --status 2>&1 | head -40 | sed 's/^/  /' | tee -a $RES
finish
