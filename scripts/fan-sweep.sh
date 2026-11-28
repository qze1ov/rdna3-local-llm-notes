#!/bin/bash
# Замер RPM от PWM для pwm3/4/5 (перед/низ/зад). Ждёт конца теста, CoolerControl на время останавливается.
# usage: sudo bash fan-sweep.sh <done_marker_file> <marker>
F=$1; MK=$2
while [ -n "$F" ] && ! grep -q "$MK" "$F" 2>/dev/null; do sleep 15; done
sleep 30   # карты остывают после теста
H=$(grep -l nct /sys/class/hwmon/*/name | xargs dirname)
restore(){ systemctl start coolercontrold; sleep 20; echo "CoolerControl: $(systemctl is-active coolercontrold)"; }
trap restore EXIT
systemctl stop coolercontrold; sleep 2
for n in 3 4 5; do echo 1 > $H/pwm${n}_enable; echo 153 > $H/pwm$n; done   # все на 60%
sleep 10
jct(){ for c in 0 1; do echo -n "$(( $(cat /sys/class/drm/card$c/device/hwmon/hwmon*/temp2_input)/1000 ))/"; done; }
echo "chan pct pwm rpm jct"
for n in 3 4 5; do
  for p in 40 50 60 70 80 85 90 95 100; do
    v=$(( p * 255 / 100 )); echo $v > $H/pwm$n; sleep 12
    r1=$(cat $H/fan${n}_input); sleep 2; r2=$(cat $H/fan${n}_input)
    echo "pwm$n $p $v $(( (r1 + r2) / 2 )) $(jct)"
  done
  echo 153 > $H/pwm$n
done
