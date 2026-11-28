#!/usr/bin/env python3
# HumanEval через OpenAI-совместимый сервер. usage: he.py <port> <tag> [limit]
import json, gzip, re, sys, subprocess, tempfile, time, urllib.request, os
port, tag = sys.argv[1], sys.argv[2]
limit = int(sys.argv[3]) if len(sys.argv) > 3 else 999
probs = [json.loads(l) for l in gzip.open(os.path.expanduser("~/bench/q/HumanEval.jsonl.gz"), "rt")][:limit]
def ask(prompt):
    body = {"model": "q", "temperature": 0, "max_tokens": 1500, "messages": [
        {"role": "user", "content": "Complete the following Python function. Reply with the complete function "
         "(including the signature and any needed imports) in a single ```python code block, no explanations.\n\n```python\n" + prompt + "\n```"}]}
    r = urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    d = json.load(urllib.request.urlopen(r, timeout=600))
    return d["choices"][0]["message"]["content"], d["usage"]["completion_tokens"]
def extract(txt):
    m = re.findall(r"```(?:python|py)?\s*\n(.*?)```", txt, re.S)
    return max(m, key=len) if m else txt
ok = 0; toks = 0; t0 = time.time(); fails = []
for p in probs:
    try:
        txt, n = ask(p["prompt"]); toks += n
        code = extract(txt)
        if f"def {p['entry_point']}" not in code: code = p["prompt"] + code
        prog = "import math, re, sys, string, collections, itertools, heapq, functools\nfrom typing import *\n" + code + "\n\n" + p["test"] + f"\ncheck({p['entry_point']})\n"
        with tempfile.NamedTemporaryFile("w", suffix=".py", delete=False) as f: f.write(prog)
        res = subprocess.run([sys.executable, f.name], capture_output=True, timeout=15)
        os.unlink(f.name)
        if res.returncode == 0: ok += 1
        else: fails.append(p["task_id"])
    except Exception as e:
        fails.append(p["task_id"] + "!")
dt = time.time() - t0
print(f"HE {tag}: pass@1 {ok}/{len(probs)} = {100*ok/len(probs):.1f}% | токенов {toks}, {dt:.0f} с")
json.dump({"tag": tag, "pass": ok, "n": len(probs), "fails": fails}, open(os.path.expanduser(f"~/bench/q/he-{tag}.json"), "w"))
