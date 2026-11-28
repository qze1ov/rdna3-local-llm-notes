# Шим для наших тестов против Strata: добавляет ключ API и model в запросы,
# а если сервер не вернул llama.cpp-шные "timings" — синтезирует их по стене (approx).
import io, json, os, time, urllib.request
_KEY = os.environ.get("STRATA_KEY", ""); _MODEL = os.environ.get("STRATA_MODEL", "")
_Req = urllib.request.Request
class Request(_Req):
    def __init__(self, url, data=None, headers=None, *a, **k):
        headers = dict(headers or {})
        if _KEY: headers.setdefault("Authorization", "Bearer " + _KEY)
        if data and _MODEL:
            try:
                d = json.loads(data)
                if isinstance(d, dict) and "messages" in d:
                    d.setdefault("model", _MODEL)
                    d.pop("chat_template_kwargs", None); d.pop("cache_prompt", None)
                    data = json.dumps(d).encode()
            except Exception: pass
        super().__init__(url, data, headers, *a, **k)
urllib.request.Request = Request
_open = urllib.request.urlopen
def urlopen(req, *a, **k):
    t = time.time(); r = _open(req, *a, **k); b = r.read(); el = max(time.time() - t, 1e-6)
    try:
        d = json.loads(b)
        if isinstance(d, dict) and "usage" in d and "timings" not in d:
            ct = d["usage"].get("completion_tokens", 0) or 0
            d["timings"] = {"predicted_per_second": ct / el, "prompt_per_second": 0, "approx": True}
            b = json.dumps(d).encode()
    except Exception: pass
    return io.BytesIO(b)
urllib.request.urlopen = urlopen
