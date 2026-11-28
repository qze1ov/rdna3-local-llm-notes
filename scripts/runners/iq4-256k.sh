#!/bin/bash
# Host B: Qwen3.6 UD-IQ4_XS, 1 карта, 256K, рабочий стек Vulkan + MTP n=3, KV q8
cd ~/bench/hc
M=~/models/llms/qwen3.6-35b-a3b
B=~/llama.cpp-vulkan/bin
while [ ! -f $M/.iq4.done ]; do sleep 10; done
export LD_LIBRARY_PATH=$B
$B/llama-server -m $M/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf -dev Vulkan1 -ngl 999 -c 262144 -fa on -ctk q8_0 -ctv q8_0 \
  -md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf --spec-type draft-mtp --spec-draft-n-max 3 -ctkd q8_0 -ctvd q8_0 \
  --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1 > srv-iq4-256k.log 2>&1 &
echo $! > srv.pid
for i in $(seq 200); do curl -s localhost:8090/health | grep -q ok && break; sleep 3; done
echo "VRAM после загрузки: $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 )) МБ"
python3 ~/bench/longcheck.py 8090 100 245
echo "VRAM после 245K: $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 )) МБ"
sed 's/timeout=2400/timeout=7200/' ~/bench/needle.py > ~/bench/needle-long.py 2>/dev/null || true
python3 ~/bench/needle-long.py 8090 8300
echo "VRAM в конце: $(( $(cat /sys/class/drm/card0/device/mem_info_vram_used)/1048576 )) МБ, junction $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 )) C"
bash stop.sh
echo IQ4_DONE
