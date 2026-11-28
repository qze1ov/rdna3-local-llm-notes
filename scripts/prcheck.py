#!/usr/bin/env python3
# strict-проверка одной длины (критерии как в комментарии к #30884). usage: prcheck.py <port> <N items>
import json, re, sys, urllib.request
port, n = sys.argv[1], int(sys.argv[2])
text = " ".join(f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n))
body = {"max_tokens": 1500, "cache_prompt": False, "temperature": 0,
        "messages": [{"role": "user", "content": text + "\n\nКратко перескажи, о чём список, и назови максимальную температуру."}]}
try:
    d = json.load(urllib.request.urlopen(urllib.request.Request(f"http://localhost:{port}/v1/chat/completions",
        json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=1800))
except Exception as e:
    print(f"{n*265//10000}K:ERR"); sys.exit()
m = d["choices"][0]["message"]; r = m.get("reasoning_content") or ""; c = m.get("content") or ""
why = []
if d["choices"][0].get("finish_reason") != "stop": why.append("no-stop")
if "69" not in c: why.append("no69")
if len(c) >= 2000: why.append("long")
if "Пункт" in c: why.append("list")
if re.search(r"([^\W_])\1{9,}|/{6,}|\?{6,}", c + r): why.append("garbage")
k = d["usage"]["prompt_tokens"]
import os
if os.environ.get("DUMP"):
    open(os.environ["DUMP"], "w").write(f"finish={d['choices'][0].get('finish_reason')} tokens={d['usage']['completion_tokens']}\n--- REASONING ---\n{r}\n--- CONTENT ---\n{c}\n")
print(f"{k//1000}K:{'ok' if not why else 'BAD(' + ','.join(why) + ')'}")
