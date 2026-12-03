#!/bin/bash
# Full A/B: IQ4 on live :8002, then Inkling (Tintero, MTP preset) on card 1 with llm-iq4 stopped, then restore.
cd ~/bench
bash quality.sh 8002 qwen3.6-35b-a3b-iq4_xs-vulkan-mtp-256k iq4
echo "$(date +%T) iq4 suite done" >> ~/bench/quality-run.log
R=~/runtimes/tintero-v0.3.0-hip-gfx1100; LOG=~/bench/tintero-serve-quality.log
restore() { kill $P 2>/dev/null; sleep 5; kill -9 $P 2>/dev/null; for q in $(ss -ltnp | grep ":8013 " | grep -oE "pid=[0-9]+" | cut -d= -f2); do kill -9 $q; done; sleep 3; systemctl --user reset-failed llm-iq4 2>/dev/null; systemctl --user start llm-iq4; echo "$(date +%T) RESTORED iq4=$(systemctl --user is-active llm-iq4)" >> ~/bench/quality-run.log; }
systemctl --user stop llm-iq4; sleep 5
cd $R && HIP_VISIBLE_DEVICES=1 .venv/bin/python serve/server.py --engine tintero --config docs/inkling2-mini/ik2-mini-gfx1100-mtp.json --host 127.0.0.1 --port 8013 > $LOG 2>&1 &
P=$!; cd ~/bench
for i in $(seq 120); do curl -s -m2 localhost:8013/v1/models | grep -q '"id"' && break; kill -0 $P 2>/dev/null || break; sleep 5; done
if curl -s -m2 localhost:8013/v1/models | grep -q '"id"'; then
  echo "$(date +%T) tintero ready" >> ~/bench/quality-run.log
  bash quality.sh 8013 inkling-2-mini inkling
else
  echo "$(date +%T) tintero FAILED" >> ~/bench/quality-run.log; tail -20 $LOG >> ~/bench/quality-run.log
fi
restore
echo "$(date +%T) ALL_DONE" >> ~/bench/quality-run.log
