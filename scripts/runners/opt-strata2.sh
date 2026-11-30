#!/bin/bash
# opt-strata2.sh (Host A): Strata — декодные флаги по одному (+ правка кода). Контроль = рабочий профиль.
H=$HOME/bench/hc; cd $H
python3 - <<'EOF'
import json, copy
src = json.load(open("$HOME/.local/state/strata/launch/iq3_s-256k.json"))
for k in ("args_written", "args_derived", "engine_ready_s", "gpus_asked"): src.pop(k, None)
src["host"] = "127.0.0.1"
def setarg(a, k, v):
    a = list(a)
    if k in a: a[a.index(k) + 1] = v
    else: a += [k, v]
    return a
V = {"s2ctl": ({}, {}),
     "sexp8": ({"STRATA_EXP_MODE": "8"}, {}),
     "ssp685": ({}, {"--spec": "6", "--spec-min-p": "0.85"}),
     "ssp65": ({}, {"--spec": "6", "--spec-min-p": "0.5"}),
     "skvres": ({}, {"--kv-resident": "32768"}),
     "spfhb": ({"STRATA_HIP_WMMA": "1", "STRATA_PF_FUSED": "1", "STRATA_HIPBLASLT_TABLE": "on"}, {})}
for n, (env, args) in V.items():
    c = copy.deepcopy(src)
    if env: c["env"] = {**c.get("env", {}), **env}
    for k, v in args.items(): c["args"] = setarg(c["args"], k, v)
    c["log"] = f"$HOME/bench/hc/eng-{n}.log"
    json.dump(c, open(f"$HOME/bench/hc/cfg-{n}.json", "w"), indent=1)
    open(f"$HOME/bench/hc/launch-{n}.sh", "w").write(
        f"#!/bin/bash\nnohup $HOME/.local/bin/strata serve --config $HOME/bench/hc/cfg-{n}.json --port 8001 > $HOME/bench/hc/srv-{n}.log 2>&1 &\necho $! > $HOME/bench/hc/srv.pid\n")
    json.dump({"name": n, "base_url": "http://127.0.0.1:8001", "model": "qwen3.8-flash-next-iq3_s",
               "launch": ["bash", f"$HOME/bench/hc/launch-{n}.sh"], "stop": ["bash", "$HOME/bench/hc/stop.sh"],
               "health_timeout_s": 2400, "concurrency": 1, "prefill_lengths": [4096, 32768], "temperature": 0.6,
               "require_ac": False}, open(f"$HOME/bench/hc/configs/{n}.json", "w"))
EOF
run(){ for n in "$@"; do
  python3 bench.py run configs/$n.json --skip-cN > runs-$n.log 2>&1
  echo "done $n"
  python3 $HOME/bench/opt-edit.py 8001 $n 3 2>&1 | tail -1
done; }
run s2ctl sexp8 ssp685 s2ctl ssp65 skvres spfhb s2ctl sexp8 ssp685 ssp65 s2ctl
bash stop.sh
python3 bench.py show | grep -E "name|s2ctl|sexp8|ssp6|skvres|spfhb"
echo OPT_STRATA2_DONE
