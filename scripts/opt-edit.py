#!/usr/bin/env python3
# opt-edit.py PORT NAME [reps] — "правка кода": вернуть файл почти без изменений (выгодно ngram/MTP). Медиана ток/с генерации.
import json, sys, time, urllib.request, statistics
port, name = sys.argv[1], sys.argv[2]; reps = int(sys.argv[3]) if len(sys.argv) > 3 else 3
funcs = []
for i in range(45):
    funcs.append(f'''def f_{i}(items, scale={i % 7 + 1}):
    """Return weighted stats for block {i}."""
    total = 0
    for k, v in enumerate(items):
        if v % {i % 5 + 2} == 0:
            total += v * scale - k
        else:
            total -= (v + {i}) // scale
    return {{"id": {i}, "total": total, "n": len(items)}}
''')
code = "\n".join(funcs)
prompt = ("Rename the function f_17 to compute_total and update nothing else. Return the COMPLETE file, "
          "unchanged otherwise, inside one ```python block, no comments before or after.\n\n```python\n" + code + "```")
def call():
    body = {"model": "q", "messages": [{"role": "user", "content": prompt}], "max_tokens": 6000, "temperature": 0,
            "cache_prompt": False, "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(f"http://127.0.0.1:{port}/v1/chat/completions", json.dumps(body).encode(),
                                 {"Content-Type": "application/json"})
    t = time.time(); d = json.load(urllib.request.urlopen(req, timeout=900)); wall = time.time() - t
    tm = d.get("timings", {}); u = d.get("usage", {})
    txt = d["choices"][0]["message"].get("content") or ""
    ok = ("def compute_total(" in txt) and ("def f_17(" not in txt) and txt.count("def ") >= 45
    tps = tm.get("predicted_per_second") or (u.get("completion_tokens", 0) / max(wall, 1e-6))
    acc = (tm.get("draft_n_accepted", 0) / tm["draft_n"]) if tm.get("draft_n") else None
    return tps, ok, u.get("completion_tokens"), acc
call()  # прогрев
res = [call() for _ in range(reps)]
med = statistics.median(r[0] for r in res)
accs = [r[3] for r in res if r[3] is not None]
print(f"EDIT {name}: tg_med={med:.1f} runs={[round(r[0],1) for r in res]} ok={all(r[1] for r in res)} "
      f"tokens={res[0][2]} accept={round(statistics.median(accs),3) if accs else '-'}", flush=True)
