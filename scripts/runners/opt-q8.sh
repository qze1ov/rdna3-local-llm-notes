#!/bin/bash
# opt-q8.sh (Host B): Qwen3.6 Q8, 2 карты, rdna tensor, 128K — подбор MTP/ngram + новая rdna-boosts. bench.py + правка кода.
H=$HOME/bench/hc; cd $H; L=$HOME/bench/opt
for i in $(seq 1080); do [ -f $L/SFORK_BUILD_DONE ] && break; sleep 10; done   # ждём конца сборок (CPU)
M=$HOME/models/llms/qwen3.6-35b-a3b
mk(){ name=$1; B=$2; shift 2
cat > launch-$name.sh <<EOF
#!/bin/bash
cd $H
env GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce LD_LIBRARY_PATH=$B $B/llama-server -dev ROCm0,ROCm1 -sm tensor -ub 2048 -b 4096 -m $M/Qwen3.6-35B-A3B-Q8_0.gguf -ngl 999 -c 131072 -fa on -ctk q8_0 -ctv q8_0 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1 $* > srv-$name.log 2>&1 &
echo \$! > srv.pid
EOF
cat > configs/$name.json <<EOF
{"name": "$name", "base_url": "http://127.0.0.1:8090", "model": "q", "launch": ["bash", "$H/launch-$name.sh"],
 "stop": ["bash", "$H/stop.sh"], "health_timeout_s": 900, "concurrency": 1, "prefill_lengths": [4096, 32768],
 "temperature": 0.6, "require_ac": false}
EOF
}
OLD=$HOME/llama.cpp-rdna/bin; NEW=$HOME/llama.cpp-rdna-new/build/bin
D="-md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf -ctkd q8_0 -ctvd q8_0"
mk m3   $OLD $D --spec-type draft-mtp --spec-draft-n-max 3
mk m4   $OLD $D --spec-type draft-mtp --spec-draft-n-max 4
mk m5   $OLD $D --spec-type draft-mtp --spec-draft-n-max 5
mk m4p  $OLD $D --spec-type draft-mtp --spec-draft-n-max 4 --spec-draft-p-min 0.75
mk madp $OLD $D --spec-type draft-mtp-adaptive --spec-draft-n-max 6
mk m3ng $OLD $D --spec-type ngram-simple,draft-mtp --spec-draft-n-max 3
mk n3   $NEW $D --spec-type draft-mtp --spec-draft-n-max 3
H2=$(grep -l nct /sys/class/hwmon/*/name | xargs dirname)
( while sleep 20; do echo "$(date +%T) j $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 ))"; done > temps-q8opt.log ) &
TL=$!
run(){ for n in "$@"; do
  [ "$n" = n3 ] && [ ! -x $NEW/llama-server ] && { echo "skip n3 (нет сборки)"; continue; }
  python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1
  echo "done $n: $(tail -c 250 runs-$n.log | tr '\n' ' ' | cut -c1-200)"
  python3 $HOME/bench/opt-edit.py 8090 $n 3 2>&1 | tail -1
done; }
run m3 m4 m5 m3 m4p madp m3ng m3 n3 m3 n3
kill $TL; bash stop.sh
python3 bench.py show | grep -E "name|^m[345]|^m4p|^madp|^m3ng|^n3"
echo "макс. хотспот: $(awk '{split($3,a,"/"); if(a[1]>m)m=a[1]; if(a[2]>m)m=a[2]} END{print m}' temps-q8opt.log) C"
echo OPT_Q8_DONE
