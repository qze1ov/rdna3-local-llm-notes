#!/bin/bash
# Нагрузка ~4 мин на обе карты + лог: температуры карт (edge/junction/mem) и реальный % на pwm3/4/5
H=$(grep -l nct /sys/class/hwmon/*/name | xargs dirname)
B=~/llama.cpp-rdna/bin; M=~/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-Q8_0.gguf
[ -f $M ] || M=${DATA:-/mnt/data}/models/llms/qwen3.6-35b-a3b/Qwen3.6-35B-A3B-Q8_0.gguf
LD_LIBRARY_PATH=$B timeout 260 $B/llama-bench -m $M -dev ROCm0/ROCm1 -sm tensor -ngl 99 -fa 1 -p 0 -n 2048 -r 50 >/dev/null 2>&1 &
L=$!
t(){ cat /sys/class/drm/card$1/device/hwmon/hwmon*/temp$2_input | awk '{printf "%d", $1/1000}'; }
echo "s  e0 j0 m0 | e1 j1 m1 | front bottom rear (%)"
for s in $(seq 0 10 270); do
  echo "$s  $(t 0 1) $(t 0 2) $(t 0 3) | $(t 1 1) $(t 1 2) $(t 1 3) | $(( $(cat $H/pwm3)*100/255 )) $(( $(cat $H/pwm4)*100/255 )) $(( $(cat $H/pwm5)*100/255 ))"
  sleep 10
done
wait $L 2>/dev/null
echo FANDIAG_DONE
