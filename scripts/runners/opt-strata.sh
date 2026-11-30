#!/bin/bash
# opt-strata.sh (Host A): Strata Flash-Next IQ3_S 256K, 2 карты — флаги gfx1100 (rxr2) против контроля. bench.py, медианы.
H=$HOME/bench/hc; cd $H
SRC=$HOME/.local/state/strata/launch/iq3_s-256k.json
python3 - <<'EOF'
import json, copy
src = json.load(open("$HOME/.local/state/strata/launch/iq3_s-256k.json"))
for k in ("args_written", "args_derived", "engine_ready_s", "gpus_asked"): src.pop(k, None)
src["host"] = "127.0.0.1"
PF = {"STRATA_UNBUFFERED_LOAD": "1", "STRATA_PF_FUSED": "1", "STRATA_HIP_WMMA": "1", "STRATA_GDN_CHUNKED": "1",
      "STRATA_PF_F16": "1", "STRATA_PA_FAST": "1", "STRATA_HC_UPMIX": "1", "STRATA_PF_GEMM": "1", "STRATA_PF_PAD": "1"}
def setarg(a, k, v):
    a = list(a); i = a.index(k); a[i + 1] = v; return a
V = {}
V["sctl"] = ({}, {})
V["spf"] = (PF, {})
V["spfdec"] = ({**PF, "STRATA_EXP_MODE": "8"}, {"--spec": "6", "--spec-min-p": "0.85", "--prefill": "auto:24576"})
V["spfdechb"] = ({**PF, "STRATA_EXP_MODE": "8", "STRATA_HIPBLASLT_TABLE": "on"}, {"--spec": "6", "--spec-min-p": "0.85", "--prefill": "auto:24576"})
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
print("configs ok")
EOF
$HOME/.local/bin/strata serve --config $H/cfg-spfdechb.json --port 8001 --plan 2>&1 | grep -iE "STRATA_|spec|prefill|error" | head -20
H2=$(grep -l nct /sys/class/hwmon/*/name | xargs dirname)
( while sleep 20; do echo "$(date +%T) j $(( $(cat /sys/class/drm/card0/device/hwmon/hwmon*/temp2_input)/1000 ))/$(( $(cat /sys/class/drm/card1/device/hwmon/hwmon*/temp2_input)/1000 ))"; done > temps-opt.log ) &
TL=$!
BENCH_FLAGS="--skip-cN" bash queue.sh sctl spf sctl spfdec spfdechb sctl
kill $TL
python3 bench.py show | grep -E "name|sctl|spf"
grep -h -iE "STRATA_|refus|not supported|turns? (it )?off" eng-spf*.log 2>/dev/null | sort | uniq -c | head -30
echo "макс. хотспот: $(awk '{split($3,a,"/"); if(a[1]>m)m=a[1]; if(a[2]>m)m=a[2]} END{print m}' temps-opt.log) C"
bash stop.sh
echo OPT_STRATA_DONE
