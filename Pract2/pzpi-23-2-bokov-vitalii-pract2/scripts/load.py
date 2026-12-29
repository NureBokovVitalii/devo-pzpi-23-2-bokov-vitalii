"""Навантаження: python3 load.py СЕКУНДИ. Рахує запити, помилки, версії та найбільшу затримку."""
import json, sys, threading, time, urllib.request
END = time.time() + float(sys.argv[1]); L = threading.Lock(); R = []
def work(kind):
    while time.time() < END:
        t = time.time(); v = "-"
        try:
            if kind == "GET": q = urllib.request.Request("http://localhost:8082/catalog")
            else: q = urllib.request.Request("http://localhost:8082/orders", data=b"email=a@b.c", method="POST")
            with urllib.request.urlopen(q, timeout=20) as r:
                b = json.load(r); s = r.status; v = b.get("version", "-")
        except urllib.error.HTTPError as e: s = e.code
        except Exception as e: s = type(e).__name__
        with L: R.append((kind, s, time.time() - t, v))
        time.sleep(0.02)
T = [threading.Thread(target=work, args=(k,)) for k in ["GET"] * 6 + ["POST"] * 3]
[t.start() for t in T]; [t.join() for t in T]
for k in ("GET", "POST"):
    x = [r for r in R if r[0] == k]; ok = [r for r in x if r[1] in (200, 201)]; d = sorted(r[2] for r in x)
    bad = {}
    for r in x:
        if r[1] not in (200, 201): bad[str(r[1])] = bad.get(str(r[1]), 0) + 1
    print(f"{k:4} запитів {len(x)}, успішних {len(ok)}, помилок {len(x)-len(ok)} {bad or ''}, p95 {d[int(len(d)*.95)]*1000:.0f} мс, макс. {d[-1]*1000:.0f} мс")
vs = {}
for r in R: vs[r[3]] = vs.get(r[3], 0) + (r[0] == "GET")
print("відповіді каталогу за версіями:", {k: v for k, v in vs.items() if v})
