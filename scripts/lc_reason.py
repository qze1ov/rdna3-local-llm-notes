#!/usr/bin/env python3
# Длинный контекст сложнее иголки: цепочки фактов (3 шага), подсчёт, последнее обновление, отсутствующий факт.
# Общий префикс -> кэш промпта; каждый вопрос отдельным запросом. usage: lc_reason.py <port> <N items> [model]
import json, sys, time, random, re, urllib.request
port, n = sys.argv[1], int(sys.argv[2]); model = sys.argv[3] if len(sys.argv) > 3 else "q"
random.seed(42)
items = [f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n)]
ins = []  # (доля глубины, текст)
# 1) цепочки: человек -> отдел -> корпус -> город (звенья разнесены по тексту)
chains = [("Захар Белоусов", "Квазар", "корпус Б-12", "Тверь"),
          ("Эльвира Ковальчук", "Пульсар", "корпус Д-4", "Калуга"),
          ("Тимофей Ракитин", "Магнетар", "корпус Ж-9", "Вологда")]
for k, (p, d, b, c) in enumerate(chains):
    ins += [(0.05 + 0.1*k, f"Сотрудник {p} числится в отделе «{d}»."),
            (0.40 + 0.1*k, f"Отдел «{d}» целиком размещён в здании «{b}»."),
            (0.75 + 0.07*k, f"Здание «{b}» находится в городе {c}.")]
# 2) подсчёт: 11 перегревов + 9 отвлекающих перезагрузок, разбросаны
for j in range(11): ins.append((random.uniform(0.02, 0.98), f"Журнал инцидентов: зафиксирован ПЕРЕГРЕВ сервера в зале {chr(1040+j)}."))
for j in range(9):  ins.append((random.uniform(0.02, 0.98), f"Журнал инцидентов: плановая ПЕРЕЗАГРУЗКА сервера в зале {chr(1060+j)}."))
# 3) последнее обновление значения
for frac, v in [(0.15, "янтарь"), (0.55, "гранит"), (0.85, "обсидиан")]:
    ins.append((frac, f"Внимание: пароль от шкафа «Омега» изменён, новый пароль — «{v}»."))
for frac, t in sorted(ins, reverse=True):
    items.insert(int(len(items) * frac), t)
text = " ".join(items)
qs = [(f"В каком городе работает сотрудник {p}? Рассуждай по шагам: отдел, здание, город. В конце напиши «Ответ: <город>».", c) for p, _, _, c in chains]
qs += [("Сколько всего записей о ПЕРЕГРЕВЕ сервера есть в журнале инцидентов? Перезагрузки не считай. В конце напиши «Ответ: <число>».", "11"),
       ("Какой пароль от шкафа «Омега» действует сейчас (после всех изменений)? В конце напиши «Ответ: <пароль>».", "обсидиан"),
       ("Какой номер телефона у дежурного по залу «Сигма»? Если в тексте этого нет, ответь «Ответ: нет данных».", "нет данных")]
ok = 0
for q, ans in qs:
    body = {"model": model, "max_tokens": 1200, "temperature": 0, "cache_prompt": True,
            "messages": [{"role": "user", "content": text + "\n\nВопрос по тексту выше: " + q}]}
    t0 = time.time()
    try:
        d = json.load(urllib.request.urlopen(urllib.request.Request(f"http://localhost:{port}/v1/chat/completions",
            json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=7200))
        c = (d["choices"][0]["message"].get("content") or "").strip()
        m = re.findall(r"Ответ:\s*(.+)", c); final = (m[-1] if m else c[-80:]).strip()
        hit = ans.lower() in final.lower(); ok += hit
        tm = d.get("timings", {})
        print(f"  {'OK  ' if hit else 'MISS'} [{ans}] -> {final[:50]!r} | prompt={d['usage']['prompt_tokens']} "
              f"pp={tm.get('prompt_per_second',0):.0f} tg={tm.get('predicted_per_second',0):.1f} t={time.time()-t0:.0f}s", flush=True)
    except Exception as e:
        print(f"  ERR [{ans}] {str(e)[:100]}", flush=True)
print(f"reason: {ok}/{len(qs)}", flush=True)
