#!/bin/bash
# av2-perf.sh (Host B): Avalon на 2 картах — варианты режима двух карт, bench.py + правка кода, чередуя с контролем.
H=$HOME/bench/hc; cd $H
D=$HOME/models/llms/avalon; B=$HOME/Avalon/build/bin
mk(){ name=$1; pre=$2; shift 2
cat > launch-$name.sh <<EOF
#!/bin/bash
cd $D
env HIP_VISIBLE_DEVICES=0,1 $pre $B/llama-server -m $D/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 -b 32768 -ub 32768 -fa on -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 -md $D/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0 --host 127.0.0.1 --port 8090 $* > $H/srv-$name.log 2>&1 &
echo \$! > $H/srv.pid
EOF
cat > configs/$name.json <<EOF
{"name": "$name", "base_url": "http://127.0.0.1:8090", "model": "q", "launch": ["bash", "$H/launch-$name.sh"],
 "stop": ["bash", "$H/stop.sh"], "health_timeout_s": 420, "concurrency": 1, "prefill_lengths": [4096, 32768],
 "temperature": 0.6, "require_ac": false}
EOF
}
mk p2 ""                                              # pipeline по умолчанию (23/25 слоёв)
mk p2full "LLAMA_STAGES_FULL_UBATCH_FROM=8192"        # целый ubatch на стадию для длинных промптов
mk p2ts "" -ts 24,24                                  # граница пополам
mk l2 "LLAMA_STAGES=0"                                # обычный layer split без конвейера
mk c2 "LLAMA_STAGES=0 GGML_MOE_CACHE_LAYER_DEVICE=1"  # 2-я карта только под кэш экспертов
mk p2nm "" --load-mode none                           # без mmap (лог предлагает)
run(){ for n in "$@"; do
  timeout 1500 python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1; rc=$?
  r=$(grep -oE '"c1_decode": [0-9.]+|"prefill_4096": [0-9.]+|"prefill_32768": [0-9.]+|"startup_s": [0-9.]+' runs-$n.log | tr '\n' ' ')
  if [ -z "$r" ]; then echo "FAIL $n rc=$rc: $(tail -3 srv-$n.log | cut -c1-160 | tr '\n' ' ')"; cp srv-$n.log srv-$n-fail-$(date +%H%M).log
    for P in $(pgrep -x llama-server); do kill $P; done; sleep 10; for P in $(pgrep -x llama-server); do kill -9 $P; done; sleep 5; continue; fi
  echo "done $n: $r"
  python3 $HOME/bench/opt-edit.py 8090 $n 3 2>&1 | tail -1
done; }
H2=$(grep -l nct /sys/class/hwmon/*/name | xargs dirname)
( while sleep 20; do echo "$(date +%T) j $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 )) ram $(free -g | awk 'NR==2{print $3}')G"; done > temps-av2.log ) &
TL=$!
run p2 p2full p2ts l2 p2 c2 p2nm p2 p2full p2ts l2 p2
kill $TL; bash stop.sh
python3 bench.py show | grep -E "name|^p2|^l2 |^c2 "
echo "макс: $(sort -t' ' -k3 temps-av2.log | tail -1)"
echo AV2_PERF_DONE
