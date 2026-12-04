#!/bin/bash
# q4-nospec.sh (hostA): Qwen4 decode without speculative decoding at 256K and 32K context. Stops a running test/server by PID first.
for p in $(pgrep -f "q4cmp.sh 8014") $(pgrep -f "engine_compare.py qwen4") $(pgrep -x llama-server); do kill $p; done
sleep 6; pgrep -x llama-server && { echo "server still alive"; exit 1; }
M=~/models/llms/qwen4-35b-a3b; B=~/runtimes/llama.cpp-vulkan-1579b02
for C in 262144 32768; do
  env LD_LIBRARY_PATH=$B $B/llama-server -dev Vulkan1 -ngl 999 -m $M/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf -c $C -fa on -ctk q8_0 -ctv q8_0 \
    --jinja --reasoning-budget 0 --parallel 1 --host 127.0.0.1 --port 8014 > /tmp/q4diag-$C.log 2>&1 &
  P=$!; for i in $(seq 60); do curl -s -m2 localhost:8014/health | grep -q ok && break; sleep 2; done
  r=$(curl -s -m180 localhost:8014/v1/chat/completions -H "Content-Type: application/json" \
     -d '{"messages":[{"role":"user","content":"Write a 400-word story about a lighthouse."}],"max_tokens":400,"temperature":0}' \
     | python3 -c 'import json,sys; t=json.load(sys.stdin)["timings"]; print(round(t["predicted_per_second"],1), "pp", round(t["prompt_per_second"],1))')
  echo "ctx=$C nospec decode=$r vram=$(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 ))M gtt=$(( $(cat /sys/class/drm/card0/device/mem_info_gtt_used)/1048576 ))M"
  grep -iE "buffer size|offload|CPU_REPACK|Vulkan_Host" /tmp/q4diag-$C.log | cut -c1-150 | head -12
  kill $P; sleep 6
done
