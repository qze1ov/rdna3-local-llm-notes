#!/bin/bash
# opt-avalon.sh (Host B): Avalon (форк llama.cpp под Flash-Next) — 2 карты (pipeline по умолчанию) и 1 карта, 256K.
# Сравнение — с Strata на Host A (то же железо): чат 71–78, правка кода 140–150, промпт 32K ~3300.
H=$HOME/bench/hc; cd $H; L=$HOME/bench/opt
for i in $(seq 1440); do [ -f $L/AVALON_MODEL_DONE ] && break; sleep 20; done
[ -f $L/AVALON_MODEL_DONE ] || { echo "модель не докачалась"; exit 1; }
D=$HOME/models/llms/avalon; B=$HOME/Avalon/build/bin
mk(){ name=$1; pre=$2; shift 2
cat > launch-$name.sh <<EOF
#!/bin/bash
cd $D
env $pre $B/llama-server -m $D/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf -c 262144 -b 32768 -ub 32768 -fa on -ctk q8_0 -ctv q4_0 --jinja --reasoning-budget 0 --parallel 1 -md $D/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf --spec-type ngram-simple,draft-mtp -ubd 256 -ctkd q8_0 -ctvd q8_0 --host 127.0.0.1 --port 8090 $* > $H/srv-$name.log 2>&1 &
echo \$! > $H/srv.pid
EOF
cat > configs/$name.json <<EOF
{"name": "$name", "base_url": "http://127.0.0.1:8090", "model": "q", "launch": ["bash", "$H/launch-$name.sh"],
 "stop": ["bash", "$H/stop.sh"], "health_timeout_s": 2400, "concurrency": 1, "prefill_lengths": [4096, 32768],
 "temperature": 0.6, "require_ac": false}
EOF
}
mk av2 "HIP_VISIBLE_DEVICES=0,1"
mk av1 "HIP_VISIBLE_DEVICES=0"
run(){ for n in "$@"; do python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1
  echo "done $n: $(grep -oE '"c1_decode": [0-9.]+|"prefill_32768": [0-9.]+|"startup_s": [0-9.]+' runs-$n.log | tr '\n' ' ')"
  python3 $HOME/bench/opt-edit.py 8090 $n 3 2>&1 | tail -1; done; }
H2=$(grep -l nct /sys/class/hwmon/*/name | xargs dirname)
( while sleep 20; do echo "$(date +%T) j $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 )) ram $(free -g | awk 'NR==2{print $3}')G"; done > temps-av.log ) &
TL=$!
run av2 av1 av2 av1
# правильность на лучшем (по чату): длинный промпт 100K/240K + иголка 240K
best=$(python3 bench.py show | awk '$1 ~ /^av[12]$/ {s[$1]+=$2; c[$1]++} END{b="";m=0; for(k in s){v=s[k]/c[k]; if(v>m){m=v;b=k}} print b}')
echo "best=$best"; bash stop.sh; bash launch-$best.sh
for i in $(seq 400); do curl -s -m2 localhost:8090/health | grep -q ok && break; sleep 5; done
python3 $HOME/bench/longcheck.py 8090 100 240 2>&1 | tail -4
python3 $HOME/bench/needle.py 8090 8300 2>&1 | tail -4
kill $TL; bash stop.sh
python3 bench.py show | grep -E "name|^av"
echo "макс: $(sort -k3 temps-av.log | tail -1)"
echo OPT_AVALON_DONE
