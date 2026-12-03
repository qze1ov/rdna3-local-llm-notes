#!/usr/bin/env python3
# Compare two OpenAI-compatible servers on the same prompts (single request + concurrency + long prompt).
# usage: engine_compare.py <tag> <base_url> <model> [conc list, default 1,2,4]
# Writes JSONL to ~/bench/engine-compare.jsonl. Stdlib only.
import json, os, random, sys, threading, time, urllib.request

TAG, BASE, MODEL = sys.argv[1], sys.argv[2].rstrip("/"), sys.argv[3]
CONC = [int(x) for x in (sys.argv[4] if len(sys.argv) > 4 else "1,2,4").split(",")]
OUT = os.path.expanduser("~/bench/engine-compare.jsonl")

def text(n_words, seed):
    random.seed(seed)
    w = "alpha river stone cloud quiet signal matrix orbit garden vector lantern copper meadow silent ember harbor north velvet".split()
    return " ".join(random.choice(w) + str(random.randint(0, 999)) for _ in range(n_words))

CODE_PROMPT = ("Write a Python function `merge_intervals(intervals)` that merges overlapping intervals, "
               "with type hints, a docstring, and five pytest tests. Then explain the complexity.")

def req(messages, max_tokens, stream=True):
    body = {"model": MODEL, "messages": messages, "max_tokens": max_tokens, "temperature": 0.6,
            "stream": stream, "stream_options": {"include_usage": True}}
    r = urllib.request.Request(BASE + "/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    t0 = time.time(); first = None; n = 0; usage = None
    with urllib.request.urlopen(r, timeout=1800) as resp:
        for line in resp:
            line = line.decode().strip()
            if not line.startswith("data:") or line == "data: [DONE]":
                continue
            d = json.loads(line[5:])
            if d.get("usage"):
                usage = d["usage"]
            for ch in d.get("choices", []):
                delta = ch.get("delta", {})
                if delta.get("content") or delta.get("reasoning_content"):
                    if first is None:
                        first = time.time()
                    n += 1
    t1 = time.time()
    out_tok = (usage or {}).get("completion_tokens") or n
    prompt_tok = (usage or {}).get("prompt_tokens")
    ttft = (first - t0) if first else None
    decode = out_tok / (t1 - first) if first and t1 > first else None
    return {"prompt_tokens": prompt_tok, "out_tokens": out_tok, "ttft_s": round(ttft, 2) if ttft else None,
            "decode_tps": round(decode, 1) if decode else None, "wall_s": round(t1 - t0, 2)}

def log(rec):
    rec = {"tag": TAG, **rec}
    print(json.dumps(rec), flush=True)
    open(OUT, "a").write(json.dumps(rec) + "\n")

# warmup
req([{"role": "user", "content": "Say hi."}], 8)

# 1) single request, code task, 3 runs
for i in range(3):
    log({"test": "code_single", "run": i, **req([{"role": "user", "content": CODE_PROMPT}], 1024)})

# 2) concurrency: N parallel code requests, aggregate tok/s
for c in CONC:
    res = []
    def worker(k):
        res.append(req([{"role": "user", "content": CODE_PROMPT + f" (variant {k})"}], 512))
    t0 = time.time()
    th = [threading.Thread(target=worker, args=(k,)) for k in range(c)]
    [x.start() for x in th]; [x.join() for x in th]
    wall = time.time() - t0
    tot = sum(r["out_tokens"] for r in res)
    log({"test": "concurrency", "conc": c, "aggregate_tps": round(tot / wall, 1),
         "per_req_decode": [r["decode_tps"] for r in res], "wall_s": round(wall, 1)})

# 3) long prompts: prefill speed + decode at depth
for words in (3000, 12000, 24000):
    msgs = [{"role": "user", "content": text(words, words) + "\nSummarize the text above in three sentences."}]
    r = req(msgs, 200)
    pp = r["prompt_tokens"] / r["ttft_s"] if r["prompt_tokens"] and r["ttft_s"] else None
    log({"test": "long_prompt", "words": words, "prefill_tps": round(pp) if pp else None, **r})
