#!/bin/bash
export PATH=$HOME/.local/bin:$PATH
D=~/bench/strata; RES=$D/pc1-strata64k-results.txt; PORT=8081; cd ~/bench
vr(){ echo $(( $(cat /sys/class/drm/card$1/device/mem_info_vram_used)/1048576 )); }
tj(){ local m=0 t; for c in 0 1; do t=$(( $(cat /sys/class/drm/card$c/device/hwmon/hwmon*/temp2_input)/1000 )); [ $t -gt $m ] && m=$t; done; echo $m; }
ram(){ free -m | awk '/Mem:/{print $3}'; }
res(){ echo "$CUR | $*" | tee -a $RES; }
cool(){ [ "$(tj)" -ge 95 ] && { res "пауза: junction $(tj)°C"; while [ "$(tj)" -ge 85 ]; do sleep 20; done; }; }
stop_strata(){
  strata launch --stop >> $D/$CUR.launch.log 2>&1 || true
  sleep 6
  for i in $(seq 20); do [ "$(vr 0)" -lt 600 -a "$(vr 1)" -lt 600 ] && break; sleep 2; done
}

# Отдельные папки с симлинками, чтобы strata launch открыл именно IQ3_XXS и IQ4_XS
mkdir -p ~/models/models/q36-iq3xxs ~/models/models/q36-iq4xs
ln -sf /mnt/data/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-IQ3_XXS.gguf ~/models/models/q36-iq3xxs/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf
ln -sf /mnt/data/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf  ~/models/models/q36-iq4xs/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf

run_one(){ # run_one <label> <gpu_arg> <ctx> <extra_args...>
  CUR=$1; local g=$2 ctx=$3; shift 3
  stop_strata; cool
  local R0=$(ram) T0=$(date +%s)
  echo "################ $CUR" | tee -a $RES
  rm -f ~/.local/state/strata/launch/*.engine.log 2>/dev/null || true
  strata launch --data-dir ~/models "$@" --context "$ctx" --gpu "$g" --vision off --tune skip --access local --port $PORT --yes --no-tui --restart > $D/$CUR.launch.log 2>&1 < /dev/null &
  local LP=$! LDONE="" code=000
  for i in $(seq 180); do
    code=$(curl -s -o /dev/null -w "%{http_code}" -m 5 localhost:$PORT/v1/models || echo 000)
    [ "$code" = 200 -o "$code" = 401 ] && break
    if ! kill -0 $LP 2>/dev/null && [ -z "$LDONE" ]; then LDONE=1; fi
    [ -n "$LDONE" ] && [ $i -gt 6 ] && ! pgrep -u $USER -f "[s]trata" >/dev/null && break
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
  head -10 ~/.local/state/strata/launch/*.engine.log 2>/dev/null | cut -c1-200 | sed "s/^/$CUR |   /" | tee -a $RES
  export PYTHONPATH=$D
  cool; timeout 1800 python3 gsqcheck.py $PORT 600 1900 2>&1 | grep -E "^short|^prompt=|^items=" | tr '\n' '; ' | sed "s/^/$CUR | строгий: /" | tee -a $RES; echo >> $RES
  cool; timeout 1800 python3 $D/strata_speed.py $PORT 2>&1 | grep -v "длинный ~100K" | sed "s/^/$CUR | /" | tee -a $RES
  res "после скорости: VRAM $(vr 0)/$(vr 1)M | RAM +$(( $(ram)-R0 ))M | junction $(tj)°C"
  cool; timeout 1200 python3 tooltest.py $PORT 2 2>&1 | head -1 | sed "s/^/$CUR | /" | tee -a $RES
  grep -iE "tok/s|hit rate|cache|split" ~/.local/state/strata/launch/*.engine.log 2>/dev/null | tail -6 | cut -c1-200 | sed "s/^/$CUR |   /" | tee -a $RES
  stop_strata
  res "конец $CUR | VRAM $(vr 0)/$(vr 1)M"
}

: > $RES
echo "=== hostA STRATA 64K Q36 + GYRO старт $(date '+%F %T') ===" | tee -a $RES
run_one strata-q36-iq3xxs-64k 0 64k --model-path ~/models/models/q36-iq3xxs --family qwen36 --model UD-Q4_K_XL
run_one strata-q36-iq4xs-64k  0 64k --model-path ~/models/models/q36-iq4xs  --family qwen36 --model UD-Q4_K_XL

echo "Жду докачки Gyro-S..." | tee -a $RES
until [ -s ~/models/models/gyro-Gyro-S/Qwen3.8-Flash-Next-Gyro-S-TQ1_0.gguf ]; do sleep 20; done
run_one strata-gyro-s-1gpu-64k  0   64k  --model-path ~/models/models/gyro-Gyro-S --family gyro --model Gyro-S
run_one strata-gyro-s-2gpu-128k 0,1 128k --model-path ~/models/models/gyro-Gyro-S --family gyro --model Gyro-S
echo "=== hostA STRATA 64K Q36 + GYRO конец $(date '+%F %T') ===" | tee -a $RES
