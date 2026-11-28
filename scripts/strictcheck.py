import json, re, sys, urllib.request
# Строгая проверка: правильно = finish_reason=stop, короткий ответ (<2000 симв.), есть "69",
# нет продолжения списка ("Пункт"), нет повторов символов (ттттт, /////).
port = sys.argv[1]
for n in map(int, sys.argv[2:]):
    text = " ".join(f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n))
    body = {"max_tokens": 6000, "cache_prompt": False,
            "messages": [{"role": "user", "content": text + "\n\nКратко перескажи, о чём список, и назови максимальную температуру."}]}
    req = urllib.request.Request(f"http://localhost:{port}/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    try:
        d = json.load(urllib.request.urlopen(req, timeout=1800))
    except Exception as e:
        print(f"items={n} ERR {str(e)[:80]}", flush=True); continue
    m = d["choices"][0]["message"]; c = (m.get("content") or "").strip(); r = m.get("reasoning_content") or ""
    fin = d["choices"][0]["finish_reason"]; pt = d["usage"]["prompt_tokens"]
    why = []
    if fin != "stop": why.append(f"finish={fin}")
    if "69" not in c: why.append("нет 69")
    if len(c) >= 2000: why.append(f"длинный {len(c)}")
    if "Пункт" in c: why.append("продолжает список")
    if re.search(r"([^\W_])\1{9,}|/{6,}|\?{6,}", c + r): why.append("мусор")
    if not c: why.append("пустой ответ")
    verdict = "OK" if not why else "BAD(" + ", ".join(why) + ")"
    print(f"prompt={pt} {verdict} | {c[:110]!r}", flush=True)
