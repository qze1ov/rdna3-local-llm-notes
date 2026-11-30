#!/bin/bash
# opt-sfork1.sh (Host A): форк Strata на ОДНОЙ карте (как у автора) против Strata 0.1.68 на одной карте, 128K
H=$HOME/bench/hc; cd $H
for P in $(pgrep -f "opt-sfork-test.sh"); do kill $P; done; bash stop.sh
python3 - <<'EOF'
import json, copy
src = json.load(open("$HOME/.local/state/strata/launch/iq3_s-256k.json"))
for k in ("args_written", "args_derived", "engine_ready_s", "gpus_asked"): src.pop(k, None)
src["host"] = "127.0.0.1"; src["gpu"] = [0]; src["layer_split"] = "auto"
a = src["args"]; a[a.index("--max-context") + 1] = "131072"
ENV = {"STRATA_PF_GU_EXACT": "1", "STRATA_WAIT_FUSE": "1", "STRATA_MMVQ_IL_PLAIN": "1", "STRATA_COMBINE_HITS": "1",
       "STRATA_ROUTE_PUB": "1", "STRATA_WAIT_COMBINE": "1", "STRATA_PF_LEAN_ISSUE": "1", "STRATA_PF_COPY2": "1",
       "STRATA_IO_THREADS": "64", "STRATA_IQ_MT_MIN": "1", "STRATA_SPEC_CUM": "0.5", "STRATA_PF_PIECE": "8192",
       "STRATA_PF_DOWN_STREAMS": "4", "STRATA_PCIE_USAGE": "1", "STRATA_PCIE_KEEP": "96"}
def mk(n, env, args, fork):
    c = copy.deepcopy(src)
    if fork: c["exe"] = "$HOME/Strata-7900xtx/build-hip/strata"; c["lib_dirs"] = ["$HOME/rocm-10.2/lib"]
    if env: c["env"] = env
    a = list(c["args"])
    for k, v in args.items():
        if k in a: a[a.index(k) + 1] = v
        else: a += [k, v]
    c["args"] = a; c["log"] = f"$HOME/bench/hc/eng-{n}.log"
    json.dump(c, open(f"$HOME/bench/hc/cfg-{n}.json", "w"), indent=1)
    open(f"$HOME/bench/hc/launch-{n}.sh", "w").write(f"#!/bin/bash\nnohup $HOME/.local/bin/strata serve --config $HOME/bench/hc/cfg-{n}.json --port 8001 > $HOME/bench/hc/srv-{n}.log 2>&1 &\necho $! > $HOME/bench/hc/srv.pid\n")
    json.dump({"name": n, "base_url": "http://127.0.0.1:8001", "model": "qwen3.8-flash-next-iq3_s",
               "launch": ["bash", f"$HOME/bench/hc/launch-{n}.sh"], "stop": ["bash", "$HOME/bench/hc/stop.sh"],
               "health_timeout_s": 2400, "concurrency": 1, "prefill_lengths": [4096, 32768], "temperature": 0.6,
               "require_ac": False}, open(f"$HOME/bench/hc/configs/{n}.json", "w"))
mk("g1ctl", {}, {}, False)
mk("g1fkp", {}, {}, True)
mk("g1fk", ENV, {"--spec": "6", "--spec-min-p": "0.5", "--lookup-chain": "3", "--prefill": "auto:32768"}, True)
EOF
run(){ for n in "$@"; do python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1
  echo "done $n: $(grep -oE '"c1_decode": [0-9.]+|"prefill_32768": [0-9.]+' runs-$n.log | tr '\n' ' ')"
  python3 $HOME/bench/opt-edit.py 8001 $n 3 2>&1 | tail -1; done; }
run g1ctl g1fkp g1fk g1ctl g1fkp g1fk g1ctl
bash stop.sh
python3 bench.py show | grep -E "name|g1"
echo OPT_SFORK1_DONE
