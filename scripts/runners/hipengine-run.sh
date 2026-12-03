#!/bin/bash
# hipEngine vs IQ4 on hostB card 1 (HIP 1). Stops llm-iq4, serves hipEngine on :8012, runs engine_compare.py, restores llm-iq4.
export PATH=/usr/lib/llvm-21/bin:$PATH; cd ~/bench; H=~/runtimes/hipengine-venv/bin; M=~/models/llms/qwen3.6-35b-a3b-paro; LOG=~/bench/hipengine-serve.log
restore() { kill $P 2>/dev/null; sleep 5; kill -9 $P 2>/dev/null; systemctl --user reset-failed llm-iq4 2>/dev/null; systemctl --user start llm-iq4; echo "$(date +%T) RESTORED iq4=$(systemctl --user is-active llm-iq4)"; }
systemctl --user stop llm-iq4; sleep 5; echo "$(date +%T) iq4 stopped"
HIP_VISIBLE_DEVICES=1 $H/hipengine serve --model $M --served-model-name qwen-paro --host 127.0.0.1 --port 8012 \
  --max-context-tokens 65536 --max-active-requests 2 --prefix-cache radix --backend hip_gfx1100 --kv-storage int8_per_token_head --speculative-mtp-serving off > $LOG 2>&1 &
P=$!
for i in $(seq 180); do curl -s -m2 localhost:8012/v1/models | grep -q qwen-paro && break; kill -0 $P 2>/dev/null || { echo "$(date +%T) SERVER DIED"; tail -30 $LOG; restore; exit 1; }; sleep 5; done
curl -s -m2 localhost:8012/v1/models | grep -q qwen-paro || { echo "$(date +%T) NOT READY after 15 min"; tail -30 $LOG; restore; exit 1; }
echo "$(date +%T) hipEngine ready after $((i*5))s"
timeout 1500 python3 engine_compare.py hipengine-paro-np2 http://127.0.0.1:8012 qwen-paro 1,2,4
echo "$(date +%T) VRAM: $(rocm-smi -d 1 --showmeminfo vram --csv 2>/dev/null | tail -1)"
restore
echo ALL_DONE
