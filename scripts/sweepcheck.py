import json, sys, urllib.request
port = sys.argv[1]
n = int(sys.argv[2])
text = " ".join(f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n))
body = {"max_tokens": 1500, "cache_prompt": False,
        "messages": [{"role": "user", "content": text + "\n\nКратко перескажи, о чём список, и назови максимальную температуру."}]}
req = urllib.request.Request(f"http://localhost:{port}/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
d = json.load(urllib.request.urlopen(req, timeout=1800))
m = d["choices"][0]["message"]; r = m.get("reasoning_content") or ""; c = m.get("content") or ""
bad = any(x in r + c for x in ["//////", "??????"])
print(f"{d['usage']['prompt_tokens']//1000}K:{'BAD' if bad else 'ok'}")
