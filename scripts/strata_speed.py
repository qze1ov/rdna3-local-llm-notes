import json, os, sys, time, uuid, urllib.request
# Скорость без stream: 1) max_tokens=1 на свежем промпте -> время чтения промпта (pp);
# 2) тот же промпт полностью (префикс уже в кэше) -> tg = completion_tokens / время. usage: strata_speed.py <port>
port = sys.argv[1]; MODEL = os.environ.get("STRATA_MODEL", "")
code = "\n".join(f"def handler_{i}(request):\n    data = request.get('item_{i}')\n    if data is None:\n        return {{'status': 404, 'id': {i}}}\n    return {{'status': 200, 'id': {i}, 'value': data}}\n" for i in range(25))
def items(n): return " ".join(f"Пункт {i}: сервер номер {i} стоит в стойке {i%7}, температура {40+i%30} градусов." for i in range(n))
cases = [("код (переписать 25 функций)", "Вот код:\n```python\n" + code + "```\nВерни этот же код целиком, только замени слово request на req. Без пояснений.", 3000),
         ("чат (короткий вопрос)", "Объясни в 5 предложениях, чем MoE-модели отличаются от плотных.", 1500),
         ("длинный ~16K", items(600) + "\n\nКратко перескажи, о чём список, и назови максимальную температуру.", 3000),
         ("длинный ~53K", items(1900) + "\n\nКратко перескажи, о чём список, и назови максимальную температуру.", 3000),
         ("длинный ~100K", items(3600) + "\n\nКратко перескажи, о чём список, и назови максимальную температуру.", 3000)]
def ask(prompt, mx):
    body = {"model": MODEL, "max_tokens": mx, "messages": [{"role": "user", "content": prompt}]}
    t = time.time()
    d = json.load(urllib.request.urlopen(urllib.request.Request(f"http://localhost:{port}/v1/chat/completions",
        json.dumps(body).encode(), {"Content-Type": "application/json"}), timeout=2400))
    return d, time.time() - t
for name, prompt, mx in cases:
    prompt = f"[{uuid.uuid4().hex[:8]}] " + prompt   # свежий префикс, чтобы не попасть в чужой кэш
    try:
        d1, t1 = ask(prompt, 1)
        d2, t2 = ask(prompt, mx)
    except Exception as e:
        print(f"  {name}: ОШИБКА {str(e)[:100]}", flush=True); continue
    pt = d1["usage"]["prompt_tokens"]; ct = d2["usage"]["completion_tokens"]; m = d2["choices"][0]["message"]
    text = m.get("content") or ""
    extra = ""
    if name.startswith("код"): extra = " | результат " + ("ok" if text.count("def handler_") == 25 and "request" not in text else "НЕВЕРНО")
    if name.startswith("длинный"): extra = " | 69: " + ("да" if "69" in text else "НЕТ")
    print(f"  {name}: prompt={pt} чтение {t1:.1f}s (~{pt/t1:.0f} ток/с) | генерация {ct} ток за {t2:.1f}s = {ct/t2:.1f} ток/с{extra}", flush=True)
