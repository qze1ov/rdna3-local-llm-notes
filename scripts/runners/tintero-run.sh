#!/bin/bash
# Tintero (Inkling-2-Mini) vs IQ4 on hostB card 1. usage: tintero-run.sh <preset.json> <tag>
PRESET=${1:-docs/inkling2-mini/ik2-mini-gfx1100.json}; TAG=${2:-tintero-ink2-nomtp}
R=~/runtimes/tintero-v0.3.0-hip-gfx1100; LOG=~/bench/tintero-serve-$TAG.log
restore() { kill $P 2>/dev/null; sleep 5; kill -9 $P 2>/dev/null; for q in $(ss -ltnp | grep ":8013 " | grep -oE "pid=[0-9]+" | cut -d= -f2); do kill -9 $q; done; sleep 3; systemctl --user reset-failed llm-iq4 2>/dev/null; systemctl --user start llm-iq4; echo "$(date +%T) RESTORED iq4=$(systemctl --user is-active llm-iq4)"; }
systemctl --user stop llm-iq4; sleep 5; echo "$(date +%T) iq4 stopped"
cd $R && HIP_VISIBLE_DEVICES=1 .venv/bin/python serve/server.py --engine tintero --config $PRESET --host 127.0.0.1 --port 8013 > $LOG 2>&1 &
P=$!
for i in $(seq 180); do curl -s -m2 localhost:8013/v1/models | grep -q '"id"' && break; kill -0 $P 2>/dev/null || { echo "$(date +%T) SERVER DIED"; tail -25 $LOG; restore; exit 1; }; sleep 5; done
curl -s -m2 localhost:8013/v1/models | grep -q '"id"' || { echo "$(date +%T) NOT READY"; tail -25 $LOG; restore; exit 1; }
MODEL=$(curl -s -m2 localhost:8013/v1/models | python3 -c "import json,sys;print(json.load(sys.stdin)['data'][0]['id'])")
echo "$(date +%T) ready after $((i*5))s model=$MODEL"
cd ~/bench && timeout 1500 python3 engine_compare.py $TAG http://127.0.0.1:8013 "$MODEL" 1,2,4
echo "$(date +%T) VRAM: $(rocm-smi -d 1 --showmeminfo vram --csv 2>/dev/null | tail -1)"
restore
echo ALL_DONE
