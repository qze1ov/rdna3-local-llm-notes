#!/bin/bash
# Loom (Inkling-2-Mini) on hostB card 1. usage: loom-up.sh start|stop
M=~/models/llms/inkling-2-mini-loom; L=~/bench/loom-serve.log
case ${1:-start} in
start)
  systemctl --user stop llm-iq4; sleep 5
  cd $M && sudo -n prlimit --memlock=unlimited:unlimited setpriv --reuid=user --regid=user --init-groups env HOME=~ \
    setsid nohup ~/runtimes/loom-0.2.0/bin/loom-serve --model=inkling-1x256k.json "--device=rdna://1?completion_spin_ns=4294967295" \
    --listen=127.0.0.1:8090 >> $L 2>&1 < /dev/null &
  for i in $(seq 120); do curl -s -m2 localhost:8090/v1/models 2>/dev/null | grep -q '"registration":"ready"' && break; sleep 3; done
  P=$(pgrep -x loom-serve | head -1)
  echo "$(date +%T) loom PID=$P ready=$(curl -s -m2 localhost:8090/v1/models | grep -c '"registration":"ready"') vram1=$(( $(cat /sys/class/drm/card1/device/mem_info_vram_used)/1048576 ))M vram2=$(( $(cat /sys/class/drm/card2/device/mem_info_vram_used 2>/dev/null || echo 0)/1048576 ))M"
  ;;
stop)
  P=$(pgrep -x loom-serve | head -1); [ -n "$P" ] && { kill $P; for i in $(seq 30); do kill -0 $P 2>/dev/null || break; sleep 1; done; kill -9 $P 2>/dev/null; }
  sleep 3; systemctl --user reset-failed llm-iq4 2>/dev/null; systemctl --user start llm-iq4
  for i in $(seq 40); do curl -s -m3 localhost:8002/health | grep -q ok && break; sleep 3; done
  echo "$(date +%T) loom stopped; iq4=$(systemctl --user is-active llm-iq4) $(curl -s -m3 localhost:8002/health)"
  ;;
esac
