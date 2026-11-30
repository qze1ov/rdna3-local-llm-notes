#!/usr/bin/env python3
# Avalon idle-spin check (port 8081 = test server): after each request wait 20 s, read card0 busy/power
import json, time, urllib.request, sys

URL = "http://localhost:8081/v1/chat/completions"
BUSY = "/sys/class/drm/card0/device/gpu_busy_percent"

def pw():
    import glob
    for h in glob.glob("/sys/class/hwmon/hwmon*"):
        try:
            if open(h + "/name").read().strip() == "amdgpu" and open(h + "/device/uevent").read().find("0000:03:00.0") >= 0:
                return int(open(h + "/power1_average").read()) // 1_000_000
        except Exception:
            pass
    return -1

def busy():
    return int(open(BUSY).read())

def req(prompt, max_tokens):
    body = json.dumps({"messages": [{"role": "user", "content": prompt}], "max_tokens": max_tokens}).encode()
    t = time.time()
    r = urllib.request.urlopen(urllib.request.Request(URL, body, {"Content-Type": "application/json"}), timeout=900)
    d = json.load(r)
    tm = d.get("timings", {})
    return time.time() - t, tm.get("prompt_n"), tm.get("predicted_n"), round(tm.get("predicted_per_second", 0), 1)

filler = "Кот сидел на окне и смотрел на дождь, вспоминая лето и тёплые дни. "
cases = [
    ("short gen1024", "Напиши подробный рассказ про осенний лес.", 1024),
    ("prompt~4K", filler * 220 + "\nСколько раз повторяется фраза? Ответь кратко.", 200),
    ("prompt~16K", filler * 900 + "\nКратко перескажи текст.", 300),
    ("prompt~40K", filler * 2300 + "\nКратко перескажи текст.", 300),
    ("short gen1024 #2", "Объясни подробно, как работает двигатель внутреннего сгорания.", 1024),
]
only = sys.argv[1:] and [int(x) for x in sys.argv[1:]]
for i, (name, p, mt) in enumerate(cases):
    if only and i not in only:
        continue
    print(f"[{time.strftime('%T')}] before {name}: busy={busy()} P={pw()}W", flush=True)
    try:
        dt, pn, gn, tps = req(p, mt)
        print(f"  done {dt:.0f}s prompt_n={pn} gen={gn} tg={tps}", flush=True)
    except Exception as e:
        print("  ERR", e, flush=True)
    samples = []
    for _ in range(4):
        time.sleep(5)
        samples.append((busy(), pw()))
    print(f"  after 5..20s: {samples}", flush=True)
    if all(b >= 90 for b, _ in samples[-2:]):
        print("  >>> STUCK: card busy with no request", flush=True)
        break
print("END", flush=True)
