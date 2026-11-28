#!/bin/bash
# Очередь локальных тестов Strata на hostA (--gpu 0,1, обе карты):
# 1) Inkling-2-Mini UD-Q4_K_XL (128K, DSpark Block-8)
# 2) Qwen3.6-35B-A3B Q8_0 (128K, MTP)
# 3) Flash-Next GSQ-RCO IQ3_S (256K, DFlash2, иголка ~235K)
# 4) Flash-Next Unsloth UD-Q4_K_XL (128K, DFlash2, 111 ГБ)
export PATH=$HOME/.local/bin:$PATH
D=~/bench/strata; RES=$D/queue-results.txt; PORT=8081; cd ~/bench
vr(){ echo $(( $(cat /sys/class/drm/card$1/device/mem_info_vram_used)/1048576 )); }
tj(){ local m=0 t; for c in 0 1; do t=$(( $(cat /sys/class/drm/card$c/device/hwmon/hwmon*/temp2_input)/1000 )); [ $t -gt $m ] && m=$t; done; echo $m; }
ram(){ free -m | awk '/Mem:/{print $3}'; }
res(){ echo "$CUR | $*" | tee -a $RES; }
cool(){ [ "$(tj)" -ge 95 ] && { res "пауза: junction $(tj)°C"; while [ "$(tj)" -ge 85 ]; do sleep 20; done; }; }
stop_strata(){
  strata launch --stop >> $D/$CUR.launch.log 2>&1 || true
  sleep 8
  local p; p=$(pgrep -u $USER -f "strata-(engine|server|inkling|hy4)|/strata/components/" || true)
  [ -n "$p" ] && { kill $p 2>/dev/null || true; sleep 5; kill -9 $p 2>/dev/null || true; }
  for i in $(seq 20); do [ "$(vr 0)" -lt 600 -a "$(vr 1)" -lt 600 ] && break; sleep 2; done
}

run_one(){ # run_one <label> <needle_items> <extra_launch_args...>
  CUR=$1; local nd=$2; shift 2
  stop_strata; cool
  local R0=$(ram) T0=$(date +%s)
  echo "################ $CUR" | tee -a $RES
  res "старт $(date '+%F %T') | до: VRAM $(vr 0)/$(vr 1) МБ, RAM ${R0} МБ | args: $*"
  rm -f ~/.local/state/strata/launch/*.engine.log 2>/dev/null || true
  strata launch "$@" --gpu 0,1 --vision off --tune skip --access local --port $PORT --yes --no-tui --restart > $D/$CUR.launch.log 2>&1 < /dev/null &
  local LP=$! LDONE="" code=000
  for i in $(seq 300); do
    code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 localhost:$PORT/v1/models || echo 000)
    [ "$code" = 200 -o "$code" = 401 ] && break
    if ! kill -0 $LP 2>/dev/null && [ -z "$LDONE" ]; then LDONE=1; fi
    [ -n "$LDONE" ] && [ $i -gt 15 ] && ! pgrep -u $USER -f "[s]trata" >/dev/null && break
    sleep 6
  done
  res "хвост launch.log:"
  grep -vE "Downloading .*… [0-9.]+ of|… [0-9]+%" $D/$CUR.launch.log | tail -6 | sed "s/^/$CUR |   /" | tee -a $RES
  export STRATA_KEY=""
  if [ "$code" = 401 ]; then export STRATA_KEY=$(strata launch --show-key 2>/dev/null | grep -oE '[A-Za-z0-9_.-]{24,}' | tail -1); fi
  local hdr=()
  [ -n "$STRATA_KEY" ] && hdr=(-H "Authorization: Bearer $STRATA_KEY")
  export STRATA_MODEL=$(curl -s -m 10 "${hdr[@]}" localhost:$PORT/v1/models | python3 -c 'import sys,json; print(json.load(sys.stdin)["data"][0]["id"])' 2>/dev/null || true)
  if [ -z "$STRATA_MODEL" ]; then
    res "НЕ ЗАГРУЗИЛАСЬ (http=$code, $(( $(date +%s)-T0 )) с)"
    tail -15 $D/$CUR.launch.log | sed "s/^/$CUR |   /" | tee -a $RES
    stop_strata; return
  fi
  res "поднялся за $(( $(date +%s)-T0 )) с: model=$STRATA_MODEL | VRAM $(vr 0)/$(vr 1) МБ | RAM +$(( $(ram)-R0 )) МБ (всего $(ram) МБ)"
  export PYTHONPATH=$D
  cool; res "строгая проверка (16K/53K):"
  timeout 2400 python3 gsqcheck.py $PORT 600 1900 2>&1 | grep -E "^short|^prompt=|^items=" | cut -c1-200 | sed "s/^/$CUR |   /" | tee -a $RES
  cool; res "скорость (без stream):"
  timeout 2400 python3 $D/strata_speed.py $PORT 2>&1 | sed "s/^/$CUR | /" | tee -a $RES
  res "после скорости: VRAM $(vr 0)/$(vr 1) МБ | RAM +$(( $(ram)-R0 )) МБ | junction $(tj)°C"
  cool; res "иголка (items=$nd):"
  timeout 3600 python3 needle.py $PORT $nd 2>&1 | cut -c1-200 | sed "s/^/$CUR | /" | tee -a $RES
  res "после иголки: VRAM $(vr 0)/$(vr 1) МБ | RAM +$(( $(ram)-R0 )) МБ | junction $(tj)°C"
  cool; res "инструменты (tooltest x2):"
  timeout 1800 python3 tooltest.py $PORT 2 2>&1 | cut -c1-200 | sed "s/^/$CUR |   /" | tee -a $RES
  res "из лога движка:"
  grep -iE "tok/s|tokens/s|hit rate|cache|split" ~/.local/state/strata/launch/*.engine.log 2>/dev/null | tail -8 | cut -c1-200 | sed "s/^/$CUR |   /" | tee -a $RES
  stop_strata
  res "конец $CUR | VRAM после стопа: $(vr 0)/$(vr 1) МБ"
}

mkdir -p $D; : > $RES
echo "=== ОЧЕРЕДЬ STRATA hostA старт $(date '+%F %T') ===" | tee -a $RES

# 1. Inkling-2-Mini UD-Q4_K_XL (128K, DSpark Block-8)
run_one strata-inkling-q4kxl 4300 \
  --model-path /mnt/data/models/llms/inkling-2-mini/Inkling-2-Mini-UD-Q4_K_XL.gguf \
  --model ud-q4_k_xl --family inkling-2-mini --context 128k

# 2. Qwen3.6-35B-A3B Q8_0 (128K, MTP)
run_one strata-qwen36-q8 4300 \
  --model-path /mnt/data/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-Q8_0.gguf \
  --model q8_0 --family qwen36 --context 128k

# 3. Flash-Next GSQ-RCO IQ3_S (256K, иголка ~235K = 8200 пунктов)
run_one strata-flash-iq3s-256k 8200 \
  --model-path /mnt/data/models/llms/qwen3.8-flash-next/GSQ-RCO-IQ3_S \
  --model iq3_s --context 256k

# 4. Flash-Next Unsloth UD-Q4_K_XL (128K, 111 ГБ)
run_one strata-flash-ud-q4kxl 4300 \
  --model-path /mnt/data/models/llms/qwen3.8-flash-next/UD-Q4_K_XL \
  --model ud-q4_k_xl --family unsloth --context 128k

echo "=== ОЧЕРЕДЬ STRATA hostA конец $(date '+%F %T') ===" | tee -a $RES
