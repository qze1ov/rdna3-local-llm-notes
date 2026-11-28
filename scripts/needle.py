import json, sys, time, urllib.request
# Иголка в стоге сена: 3 факта на 10/50/90% глубины длинного списка, каждый спрашиваем отдельно.
# Префикс одинаковый -> cache_prompt=True, prefill один раз. usage: needle.py <port> <N items>
port, n = sys.argv[1], int(sys.argv[2])
facts = [(0.10, "Код доступа к складу «Альфа»: 7413.", "Какой код доступа к складу «Альфа»?", "7413"),
         (0.50, "Пароль от стойки «Бета» — слово «малахит».", "Какой пароль от стойки «Бета»?", "малахит"),
         (0.90, "Дежурный инженер в ночь на пятницу — Аркадий Свиридов.", "Кто дежурный инженер в ночь на пятницу?", "Свиридов")]
items = [f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n)]
for frac, fact, _, _ in sorted(facts, reverse=True):
    items.insert(int(len(items) * frac), fact)
text = " ".join(items)
ok = 0
for frac, _, q, ans in facts:
    body = {"max_tokens": 4000, "cache_prompt": True,
            "messages": [{"role": "user", "content": text + "\n\nОтветь коротко на вопрос по тексту выше: " + q}]}
    t0 = time.time()
    d = json.load(urllib.request.urlopen(urllib.request.Request(f"http://localhost:{port}/v1/chat/completions",
        json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=2400))
    c = (d["choices"][0]["message"].get("content") or "").strip()
    hit = ans.lower() in c.lower(); ok += hit
    tm = d.get("timings", {})
    print(f"  needle {int(frac*100)}%: {'OK' if hit else 'MISS'} | prompt={d['usage']['prompt_tokens']} "
          f"pp={tm.get('prompt_per_second',0):.0f} tg={tm.get('predicted_per_second',0):.1f} t={time.time()-t0:.0f}s | {c[:70]!r}", flush=True)
print(f"needle: {ok}/3", flush=True)
