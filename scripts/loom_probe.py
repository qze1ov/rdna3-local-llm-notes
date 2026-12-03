#!/usr/bin/env python3
# Probe how long a prompt Loom accepts before RESOURCE_EXHAUSTED. usage: loom-probe.py N1 N2 ...
import json, sys, time, urllib.request
def post(body):
    r = urllib.request.Request("http://127.0.0.1:8090/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    t = time.time()
    try:
        d = json.load(urllib.request.urlopen(r, timeout=1800)); return 200, d, time.time() - t
    except Exception as e:
        return type(e).__name__, str(e)[:160], time.time() - t
for n in map(int, sys.argv[1:]):
    items = [f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n)]
    c, d, t = post({"model": "inkling-2-mini-loom", "messages": [{"role": "user", "content": " ".join(items) + "\nКакая максимальная температура? Коротко."}], "max_tokens": 300})
    print(n, "items:", c, round(t, 1), "s", d if c != 200 else (d["usage"]["prompt_tokens"], d["choices"][0]["message"].get("content", "")[:60]), flush=True)
    if c != 200:
        break
