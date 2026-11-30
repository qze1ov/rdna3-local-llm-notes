#!/bin/bash
# opt-q8b.sh (Host B): вторая волна — ngram-simple в комбинациях, повтор контроля; затем strictcheck лучшего.
H=$HOME/bench/hc; cd $H
for P in $(pgrep -f opt-sfork.sh); do kill $P; done   # форк Strata собирается на Host A
for i in $(seq 1080); do grep -q OPT_Q8_DONE opt-q8.out && break; sleep 10; done
M=$HOME/models/llms/qwen3.6-35b-a3b; OLD=$HOME/llama.cpp-rdna/bin
mk(){ name=$1; shift
cat > launch-$name.sh <<EOF
#!/bin/bash
cd $H
env GGML_CUDA_MMB_RDNA3=0 GGML_CUDA_ALLREDUCE=ce LD_LIBRARY_PATH=$OLD $OLD/llama-server -dev ROCm0,ROCm1 -sm tensor -ub 2048 -b 4096 -m $M/Qwen3.6-35B-A3B-Q8_0.gguf -ngl 999 -c 131072 -fa on -ctk q8_0 -ctv q8_0 --jinja --reasoning-budget 0 --host 127.0.0.1 --port 8090 --parallel 1 -md $M/Qwen3.6-35B-A3B-MTP-ONLY-Q8_0.gguf -ctkd q8_0 -ctvd q8_0 $* > srv-$name.log 2>&1 &
echo \$! > srv.pid
EOF
cat > configs/$name.json <<EOF
{"name": "$name", "base_url": "http://127.0.0.1:8090", "model": "q", "launch": ["bash", "$H/launch-$name.sh"],
 "stop": ["bash", "$H/stop.sh"], "health_timeout_s": 900, "concurrency": 1, "prefill_lengths": [4096, 32768],
 "temperature": 0.6, "require_ac": false}
EOF
}
mk ngadp --spec-type ngram-simple,draft-mtp-adaptive --spec-draft-n-max 6
mk ng5   --spec-type ngram-simple,draft-mtp --spec-draft-n-max 5
mk ngmod --spec-type ngram-mod,draft-mtp --spec-draft-n-max 3
run(){ for n in "$@"; do python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1; echo "done $n"
  python3 $HOME/bench/opt-edit.py 8090 $n 3 2>&1 | tail -1; done; }
run m3 m3ng ngadp ng5 ngmod m3 m3ng ngadp m3
# строгая проверка длинного промпта и иголка на ngram-simple+MTP (сервер с 128K)
bash launch-m3ng.sh; for i in $(seq 120); do curl -s -m2 localhost:8090/health | grep -q ok && break; sleep 3; done
python3 $HOME/bench/longcheck.py 8090 50 100 2>&1 | tail -6
python3 $HOME/bench/needle.py 8090 3500 2>&1 | tail -4
bash stop.sh
python3 bench.py show | grep -E "name|^m3 |^m3ng|^ngadp|^ng5|^ngmod" | tail -12
echo OPT_Q8B_DONE
