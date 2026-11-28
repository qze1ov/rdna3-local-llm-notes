#!/usr/bin/env python3
# Параллельные запросы: N потоков, round-robin по эндпоинтам. usage: conc.py <tag> <url1>[,<url2>] 1 2 4 8
import json, sys, time, threading, urllib.request, random
tag, urls = sys.argv[1], sys.argv[2].split(",")
words = "сервер стойка температура питание сеть диск память процессор охлаждение кабель".split()
def prompt(i):
    random.seed(i)
    body = " ".join(random.choice(words) for _ in range(900))
    return f"Задача {i}. Вот журнал событий: {body}\n\nНапиши подробный отчёт о состоянии оборудования, минимум 400 слов."
def one(url, i, out):
    b = {"model": "q", "temperature": 0.6, "max_tokens": 512, "messages": [{"role": "user", "content": prompt(i)}]}
    t = time.time()
    d = json.load(urllib.request.urlopen(urllib.request.Request(url + "/v1/chat/completions", json.dumps(b).encode(), {"Content-Type": "application/json"}), timeout=900))
    out.append((d["usage"]["completion_tokens"], time.time() - t, d.get("timings", {}).get("predicted_per_second", 0)))
for n in map(int, sys.argv[3:]):
    res = []
    for rep in range(2):  # 2 волны, берём вторую (прогретую)
        out = []; th = [threading.Thread(target=one, args=(urls[k % len(urls)], 1000*rep + 10*n + k, out)) for k in range(n)]
        t0 = time.time(); [x.start() for x in th]; [x.join() for x in th]; wall = time.time() - t0
        res = (sum(o[0] for o in out) / wall, sorted(o[2] for o in out))
    per = res[1]
    print(f"{tag} N={n}: суммарно {res[0]:.0f} ток/с | на поток {per[len(per)//2]:.0f} (мин {per[0]:.0f})", flush=True)
