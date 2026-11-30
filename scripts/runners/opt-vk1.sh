#!/bin/bash
# opt-vk1.sh (Host B): 1 карта Vulkan, Qwen3.6 UD-IQ4_XS + MTP n3 — с ngram-simple и без (пока качается Avalon)
H=$HOME/bench/hc; cd $H; M=$HOME/models/llms/qwen3.6-35b-a3b; V=$HOME/llama.cpp-vulkan/bin
mk(){ name=$1; shift
cat > launch-$name.sh <<EOF
#!/bin/bash
cd $H
env LD_LIBRARY_PATH=$V $V/llama-server -dev Vulkan1 -m $M/Qwen3.6-35B-A3B-UD-IQ4_XS.gguf -md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf -ctkd q8_0 -ctvd q8_0 -ngl 999 -c 131072 -fa on -ctk q8_0 -ctv q8_0 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1 $* > srv-$name.log 2>&1 &
echo \$! > srv.pid
EOF
cat > configs/$name.json <<EOF
{"name": "$name", "base_url": "http://127.0.0.1:8090", "model": "q", "launch": ["bash", "$H/launch-$name.sh"],
 "stop": ["bash", "$H/stop.sh"], "health_timeout_s": 900, "concurrency": 1, "prefill_lengths": [4096, 32768],
 "temperature": 0.6, "require_ac": false}
EOF
}
mk v1m3   --spec-type draft-mtp --spec-draft-n-max 3
mk v1m3ng --spec-type ngram-simple,draft-mtp --spec-draft-n-max 3
run(){ for n in "$@"; do python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1; echo "done $n"
  python3 $HOME/bench/opt-edit.py 8090 $n 3 2>&1 | tail -1; done; }
run v1m3 v1m3ng v1m3 v1m3ng v1m3
bash stop.sh
python3 bench.py show | grep -E "name|v1m3"
echo OPT_VK1_DONE
