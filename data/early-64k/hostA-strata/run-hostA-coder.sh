#!/bin/bash
# Тест Qwen3.8-Flash-Next Coder IQ1_M (58 ГБ на диске, под ~32 ГБ RAM) на hostA:
# 1) На 1 карте (--gpu 0, 128K) — для рубрики «1 карта + 32 ГБ RAM»
# 2) На 2 картах (--gpu 0,1, 128K) — для таблицы Strata на 2 картах
export PATH=$HOME/.local/bin:$PATH
D=~/bench/strata; RES=$D/pc1-coder-results.txt; PORT=8081; cd ~/bench
vr(){ echo $(( $(cat /sys/class/drm/card$1/device/mem_info_vram_used)/1048576 )); }
tj(){ local m=0 t; for c in 0 1; do t=$(( $(cat /sys/class/drm/card$c/device/hwmon/hwmon*/temp2_input)/1000 )); [ $t -gt $m ] && m=$t; done; echo $m; }
ram(){ free -m | awk '/Mem:/{print $3}'; }
res(){ echo "$CUR | $*" | tee -a $RES; }
cool(){ [ "$(tj)" -ge 95 ] && { res "пауза: junction $(tj)°C"; while [ "$(tj)" -ge 85 ]; do sleep 20; done; }; }
stop_strata(){
  strata launch --stop >> $D/$CUR.launch.log 2>&1 || true
  sleep 6
  local p; p=$(pgrep -u $USER -f "strata-(engine|server|inkling|hy4)|/strata/components/" || true)
  [ -n "$p" ] && { kill $p 2>/dev/null || true; sleep 4; kill -9 $p 2>/dev/null || true; }
  for i in $(seq 20); do [ "$(vr 0)" -lt 600 -a "$(vr 1)" -lt 600 ] && break; sleep 2; done
}

run_coder(){ # run_coder <label> <gpu_arg>
  CUR=$1; local g=$2
  stop_strata; cool
  local R0=$(ram) T0=$(date +%s)
  echo "################ $CUR" | tee -a $RES
  rm -f ~/.local/state/strata/launch/*.engine.log 2>/dev/null || true
  strata launch --data-dir ~/models --model-path ~/models/models/coder-IQ1_M --family coder --model iq1_m \
    --context 128k --gpu "$g" --vision off --tune skip --access local --port $PORT --yes --no-tui --restart > $D/$CUR.launch.log 2>&1 < /dev/null &
  local LP=$! LDONE="" code=000
  for i in $(seq 240); do
    code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 localhost:$PORT/v1/models || echo 000)
    [ "$code" = 200 -o "$code" = 401 ] && break
    if ! kill -0 $LP 2>/dev/null && [ -z "$LDONE" ]; then LDONE=1; fi
    [ -n "$LDONE" ] && [ $i -gt 15 ] && ! pgrep -u $USER -f "[s]trata" >/dev/null && break
    sleep 5
  done
  export STRATA_KEY=""
  export STRATA_MODEL=$(curl -s -m 10 localhost:$PORT/v1/models | python3 -c 'import sys,json; print(json.load(sys.stdin)["data"][0]["id"])' 2>/dev/null || true)
  if [ -z "$STRATA_MODEL" ]; then
    res "НЕ ЗАГРУЗИЛАСЬ (http=$code)"
    tail -15 $D/$CUR.launch.log | sed "s/^/$CUR |   /" | tee -a $RES
    stop_strata; return
  fi
  res "поднялся за $(( $(date +%s)-T0 )) с: model=$STRATA_MODEL | VRAM $(vr 0)/$(vr 1)M | RAM +$(( $(ram)-R0 ))M (всего $(ram)M)"
  export PYTHONPATH=$D
  cool; timeout 1800 python3 gsqcheck.py $PORT 600 1900 2>&1 | grep -E "^short|^prompt=|^items=" | tr '\n' '; ' | sed "s/^/$CUR | строгий: /" | tee -a $RES; echo >> $RES
  cool; timeout 1800 python3 $D/strata_speed.py $PORT 2>&1 | sed "s/^/$CUR | /" | tee -a $RES
  res "после скорости: VRAM $(vr 0)/$(vr 1)M | RAM +$(( $(ram)-R0 ))M | junction $(tj)°C"
  cool; timeout 2400 python3 needle.py $PORT 4300 2>&1 | cut -c1-200 | sed "s/^/$CUR | /" | tee -a $RES
  res "после иголки: VRAM $(vr 0)/$(vr 1)M | RAM +$(( $(ram)-R0 ))M | junction $(tj)°C"
  cool; timeout 1200 python3 tooltest.py $PORT 2 2>&1 | head -1 | sed "s/^/$CUR | /" | tee -a $RES
  grep -iE "tok/s|hit rate|cache|split" ~/.local/state/strata/launch/*.engine.log 2>/dev/null | tail -6 | cut -c1-200 | sed "s/^/$CUR |   /" | tee -a $RES
  stop_strata
  res "конец $CUR | VRAM $(vr 0)/$(vr 1)M"
}

: > $RES
echo "=== hostA STRATA CODER IQ1_M старт $(date '+%F %T') ===" | tee -a $RES
run_coder strata-coder-iq1m-1gpu 0
run_coder strata-coder-iq1m-2gpu 0,1
echo "=== hostA STRATA CODER IQ1_M конец $(date '+%F %T') ===" | tee -a $RES
