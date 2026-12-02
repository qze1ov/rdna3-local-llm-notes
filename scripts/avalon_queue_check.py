#!/usr/bin/env python3
# usage: avalon_queue_check.py <avalon bin dir> <tag> [ENV=VAL ...] [-- extra llama-server args]
#   Q67_IMG=<png> adds an image request (needs --mmproj). Records compute queues per GPU (kfd gpuid),
#   GPU busy %/power (rocm-smi, cards 0 and 1) 20 s after: load, 1024-token gen, 5.6K and 19.7K prompts.
# Avalon issue #67 (idle GPU spin at the 9th compute queue).
import json, os, random, subprocess, sys, time, urllib.request
BIN, TAG = sys.argv[1], sys.argv[2]
rest = sys.argv[3:]; XARGS = rest[rest.index("--")+1:] if "--" in rest else []
ENV_EXTRA = dict(a.split("=",1) for a in (rest[:rest.index("--")] if "--" in rest else rest))
IMG = os.environ.get("Q67_IMG")
M = os.path.expanduser("~/models/llms/avalon"); RL = os.path.expanduser("~/runtimes/rocm-10.2/lib"); PORT = 8011
LOG = os.path.expanduser(f"~/bench/avalon-q-{TAG}.log"); OUT = os.path.expanduser("~/bench/avalon-queues.jsonl")
env = dict(os.environ, LD_LIBRARY_PATH=f"{BIN}:{RL}:{RL}/llvm/lib/x86_64-unknown-linux-gnu:{RL}/llvm/lib/clang/24/lib/x86_64-unknown-linux-gnu", **{"HIP_VISIBLE_DEVICES": "0", **ENV_EXTRA})
env.pop("GPU_MAX_HW_QUEUES", None) if "GPU_MAX_HW_QUEUES" not in ENV_EXTRA else None
cmd = [f"{BIN}/llama-server", "-m", f"{M}/Qwen3.8-Flash-Next-Avalon-IQ3KS-00001-of-00033.gguf", "-c", "262144", "-b", "32768", "-ub", "32768", "-fa", "on",
       "-ctk", "q8_0", "-ctv", "q4_0", "--jinja", "--reasoning-budget", "0", "--parallel", "1",
       "-md", f"{M}/MTP/mtp-Qwen3.8-Flash-Next-shared-IQ3K-IQ4NL-FR65k.gguf", "--spec-type", "ngram-simple,draft-mtp", "-ubd", "256", "-ctkd", "q8_0", "-ctvd", "q8_0",
       "--host", "127.0.0.1", "--port", str(PORT)] + XARGS
p = subprocess.Popen(cmd, env=env, stdout=open(LOG, "w"), stderr=subprocess.STDOUT)
def post(body, t=900):
    r = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(r, timeout=t))
def card():
    j = json.loads(subprocess.run(["rocm-smi", "-d", "0", "1", "-u", "-P", "--json"], capture_output=True, text=True).stdout)
    out = []
    for k in ("card0", "card1"):
        c = j[k]; out.append((int(c.get("GPU use (%)", -1)), next((float(v) for kk, v in c.items() if "Power" in kk), -1.0)))
    return out
def queues():
    d = f"/sys/class/kfd/kfd/proc/{p.pid}/queues"; per = {}
    try:
        for q in os.listdir(d):
            if open(f"{d}/{q}/type").read().strip() == "0":
                g = open(f"{d}/{q}/gpuid").read().strip(); per[g] = per.get(g, 0) + 1
    except Exception: return {"err": -1}
    return per
def sample(step, extra=None):
    time.sleep(20); s = []
    for _ in range(5): time.sleep(1); s.append(card())
    rec = {"tag": TAG, "step": step, "queues": queues()}
    for i in (0, 1):
        rec[f"gpu{i}_busy"] = round(sum(x[i][0] for x in s) / len(s)); rec[f"gpu{i}_W"] = round(sum(x[i][1] for x in s) / len(s), 1)
    if extra: rec.update(extra)
    print(json.dumps(rec), flush=True); open(OUT, "a").write(json.dumps(rec) + chr(10))
def text(n_words, seed):
    random.seed(seed); w = "alpha river stone cloud quiet signal matrix orbit garden vector lantern copper meadow silent ember harbor north velvet".split()
    return " ".join(random.choice(w) + str(random.randint(0, 999)) for _ in range(n_words))
try:
    t0 = time.time()
    for _ in range(600):
        try:
            if json.load(urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=3)).get("status") == "ok": break
        except Exception: pass
        if p.poll() is not None: sys.exit(f"server died, see {LOG}")
        time.sleep(2)
    sample("after_load", {"load_s": round(time.time() - t0)})
    r = post({"messages": [{"role": "user", "content": "Write a long story about a lighthouse keeper."}], "max_tokens": 1024})
    sample("after_1024_gen", {"tg": round(r["timings"]["predicted_per_second"], 1)})
    for name, n in (("prompt_5k", 1400), ("prompt_19k", 5000)):
        r = post({"messages": [{"role": "user", "content": text(n, n) + "\nSummarize the above in one sentence."}], "max_tokens": 200})
        t = r["timings"]; sample(f"after_{name}", {"n_prompt": t["prompt_n"], "pp": round(t["prompt_per_second"]), "tg": round(t["predicted_per_second"], 1)})
    if IMG:
        import base64; b = base64.b64encode(open(IMG, "rb").read()).decode()
        r = post({"messages": [{"role": "user", "content": [{"type": "text", "text": "Describe this image in one sentence."}, {"type": "image_url", "image_url": {"url": "data:image/png;base64," + b}}]}], "max_tokens": 60})
        sample("after_image", {"answer": r["choices"][0]["message"]["content"][:120], "n_prompt": r["timings"]["prompt_n"]})
finally:
    p.terminate()
    try: p.wait(60)
    except Exception: p.kill()
