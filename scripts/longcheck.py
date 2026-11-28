import json, re, sys, time, urllib.request
# strictcheck для длинного контекста: цель в тысячах токенов, печатает pp/tg из timings.
# usage: python3 longcheck.py <port> 100 250 500 980   (на ПК: ~/bench/longcheck.py)
# Число пунктов калибруется через /tokenize сервера (токенов на пункт плавает 27-30 и
# зависит от модели/номера пункта; фиксированный коэффициент давал +4-5% и HTTP 400 у границы -c).
# Цель всё равно держать <= ~95% от -c минус max_tokens: шаблон чата добавляет свои токены.
port = sys.argv[1]
item = lambda i: f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов."

def post(path, body, timeout):
    req = urllib.request.Request(f"http://localhost:{port}{path}", json.dumps(body).encode(), {"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req, timeout=timeout))

def tok_per_item(n):
    # калибровка на хвосте списка нужной длины (длинные номера дают больше токенов)
    lo = max(0, n - 2000)
    try:
        t = post("/tokenize", {"content": " ".join(item(i) for i in range(lo, n))}, 60)
        return len(t["tokens"]) / (n - lo)
    except Exception:
        return 30.5  # запас, если /tokenize нет (не llama.cpp)

for k in map(int, sys.argv[2:]):
    target = k * 1000
    n = int(target / 28.0)
    for _ in range(2):  # два шага уточнения
        n = int(target / tok_per_item(n))
    text = " ".join(item(i) for i in range(n))
    body = {"max_tokens": 1500, "cache_prompt": False, "temperature": 0,
            "messages": [{"role": "user", "content": text + "\n\nКратко перескажи, о чём список, и назови максимальную температуру."}]}
    t0 = time.time()
    try:
        d = post("/v1/chat/completions", body, 7200)
    except urllib.error.HTTPError as e:
        print(f"target={k}K items={n} HTTP {e.code} {e.read()[:200]!r}", flush=True); continue
    except Exception as e:
        print(f"target={k}K ERR {str(e)[:100]}", flush=True); continue
    m = d["choices"][0]["message"]; c = (m.get("content") or "").strip(); r = m.get("reasoning_content") or ""
    fin = d["choices"][0]["finish_reason"]; pt = d["usage"]["prompt_tokens"]; tm = d.get("timings") or {}
    why = []
    if fin != "stop": why.append(f"finish={fin}")
    if "69" not in c: why.append("нет 69")
    if len(c) >= 2000: why.append(f"длинный {len(c)}")
    if "Пункт" in c: why.append("продолжает список")
    if re.search(r"([^\W_])\1{9,}|/{6,}|\?{6,}", c + r): why.append("мусор")
    if not c: why.append("пустой")
    v = "OK" if not why else "BAD(" + ", ".join(why) + ")"
    print(f"prompt={pt} {v} pp={tm.get('prompt_per_second',0):.0f} t/s tg={tm.get('predicted_per_second',0):.1f} t/s wall={time.time()-t0:.0f}s | {c[:100]!r}", flush=True)
