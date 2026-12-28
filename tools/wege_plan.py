"""Rechnet für jede erreichbare Kachel eines Levels den besten nächsten Zug zum Ziel und schreibt ihn als JSON für tools/test_wege.gd:
    python tools/wege_plan.py levels/level_03.txt plan.json
Benutzt dieselbe Sprungrechnung wie tools/pruefe_level.py. Wacklige Sprünge (ein paar Pixel daneben = Absturz) werden gemieden."""
import heapq
import json
import sys

import pruefe_level as P
from pruefe_level import FEDER, GEHEN, KISSEN, RENNEN, RENNSPRUNG, SPRUNG, T


def flug(l, x, y, dx, *a, **k):
    """Flug, der dx Pixel neben der Kachelmitte beginnt"""
    alt = P.T
    return P.flug(l, x + dx / alt, y, *a, **k)


def zuege(l, art, x, y):
    """Alle Züge ab hier: (Zielzustand, Zug, Dauer)"""
    stumm = set()

    def werte(name, start, vx, vy, r, halten, wende, wind=False, v=None):
        sx = start - x
        e = flug(l, x + sx, y, 0, vx, vy, r, halten, wende, stumm, wind)
        if not e or not 0 <= e[1] < l.b or e[1:] == (x, y):
            return None
        kosten = 0.7 + abs(e[1] - x) * 0.05
        for dx, f in ((-12, 0.94), (26 if vy == -RENNSPRUNG else 10, 1.04)):
            q = flug(l, x + sx, y, dx, vx * f, vy, r, halten, wende, stumm, wind)
            if not q:
                kosten += 6.0
            elif abs(q[1] - e[1]) > 1 or abs(q[2] - e[2]) > 1:
                kosten += 1.0
        ziel = ("w" if e[0] == "wind" else "s", e[1], e[2])
        if ziel[0] == "s" and any(l.z(ziel[1] + k, ziel[2] + 1) in "12" for k in (0,)):
            kosten += 1.5
        if ziel[0] == "w":
            ziel = ("w", windmitte(l, ziel[1], ziel[2])[0], ziel[2])
        return ziel, [name, r, v if v is not None else abs(vx), min(halten, 9), wende if wende is not None else 9], kosten
    aus = []
    c = l.z(x, y)
    if art == "s" and c in "^p":
        for r in (-1, 0, 1):
            for v in ((0.0,) if r == 0 else (120.0, GEHEN, RENNEN)):
                for w in (None, 0.6, 0.95):
                    aus.append(werte("feder", x, r * v, -(FEDER if c == "^" else KISSEN), r, 99, w))
        return [a for a in aus if a]
    if art == "s":
        if (x, y) in l.wind:
            aus.append((("w", windmitte(l, x, l.wind[(x, y)])[0], l.wind[(x, y)]), ["warte", 0, 0, 0, 9], 1.6))
        for r in (-1, 1):
            nx = x + r
            if not l.fest(nx, y) and 0 <= nx < l.b:
                if l.fest(nx, y + 1) or (nx, y + 1) in l.brett:
                    aus.append((("s", nx, y), ["gehe", r, GEHEN, 0, 9], 0.18))
                else:
                    for v in (60.0, GEHEN):
                        aus.append(werte("falle", nx, r * v, 0.0, r, 99, None))
    for r in (-1, 1):
        boden = art == "s" and (x, y) not in l.wind and (x, y + 1) not in l.wind and all((l.fest(x - r * k, y + 1) or l.z(x - r * k, y + 1) in "=") and not l.fest(x - r * k, y) and l.z(x - r * k, y) not in "^p!" for k in ((1, 2, 3, 4) if l.glatt else (1, 2)))
        for v, s in ((GEHEN, SPRUNG), (90.0, SPRUNG), (RENNEN, SPRUNG)) + (((RENNEN, RENNSPRUNG),) if boden else ()):
            for halten in (99, 0.10):
                for wende in (None, 0.35, 0.95):
                    # aus dem Stand: die Figur beginnt ohne Tempo und beschleunigt in der Luft
                    vx = r * v if s == RENNSPRUNG else 0.0
                    if s == RENNSPRUNG:
                        aus.append(werte("lauf", x, vx, -s, r, halten, wende, False))
                    else:
                        e = stand(l, x, y, r, v, s, halten, wende, art == "w")
                        if e:
                            aus.append((e[0], e[1], e[2] + (2.5 if v == RENNEN else 0.0)))      # im Flug rennen: nur wenn nötig
    # senkrecht hoch auf ein Brett
    e = stand(l, x, y, 0, 0.0, SPRUNG, 99, None, art == "w")
    if e:
        aus.append(e)
    return [a for a in aus if a]


def windmitte(l, x, y):
    """Mittlere Spalte dieses Aufwinds und wie weit die echte Mitte neben der Kachelmitte liegt"""
    a = b = x
    while (a - 1, y) in l.wind:
        a -= 1
    while (b + 1, y) in l.wind:
        b += 1
    m = (a + b + 1) * 0.5
    return int(m), (m - int(m) - 0.5) * T


def stand(l, x, y, r, v, s, halten, wende, wind):
    daneben = windmitte(l, x, y)[1] if wind else 0.0

    def f(dx):
        return flug_stand(l, x, y, dx + daneben, r, v, s, halten, wende, wind)
    e = f(0)
    if not e or not 0 <= e[1] < l.b or e[1:] == (x, y):
        return None
    kosten = 0.75 + abs(e[1] - x) * 0.05
    for dx in (-9, 9):
        q = f(dx)
        if not q:
            kosten += 6.0
        elif abs(q[1] - e[1]) > 1 or abs(q[2] - e[2]) > 1:
            kosten += 1.0
    if e[0] != "wind" and l.z(e[1], e[2] + 1) in "12":
        kosten += 1.5
    wo = windmitte(l, e[1], e[2])[0] if e[0] == "wind" else e[1]
    if wind and e[0] == "wind" and (wo, e[2]) == (x, y):
        return None
    return ("w" if e[0] == "wind" else "s", wo, e[2]), ["sprung", r, v, min(halten, 9), wende if wende is not None else 9], kosten


def flug_stand(l, x, y, dx, r, v, s, halten, wende, wind):
    # P.flug nimmt das Tempo vom Start als Zieltempo; hier beginnt es bei 0, darum eine eigene kleine Fassung
    px, py, t = (x + 0.5) * T + dx, (y + (0.2 if wind else 1)) * T - 0.01, 0.0
    vx, vy = 0.0, -s
    while t < 3.2:
        t += P.DT
        ziel = v * r
        if wende is not None and t > wende:
            ziel = -ziel if wende < 0.9 else 0.0
        vx += max(-1400 * P.DT, min(1400 * P.DT, ziel - vx))
        if t > halten and vy < -200 and halten < 9:
            vy *= 0.5
            halten = 99
        vy = min(vy + P.SCHWER * (1.15 if vy > 0 else 1.0) * P.DT, P.FALL)
        kx, ky = int(px // T), int((py - 8) // T)
        oben = l.wind.get((kx, ky))
        if oben is not None and not (wind and vy < 0) and (kx != x or t > 0.5):
            if vy > 0 and l.windfuss[(kx, ky)] - py < vy * vy / 12800 + 30 and not l.fest(kx, int(l.windfuss[(kx, ky)] // T)):
                return None
            if vy > 0 or ky <= oben + 1:          # wer hineinfällt, lenkt gegen und bleibt drin
                return ("wind", kx, oben)
            vy = min(vy, -430.0)
        nx = px + vx * P.DT
        if P.trifft(l, nx, py):
            vx = 0.0
        else:
            px = nx
        ny = py + vy * P.DT
        if vy < 0:
            if P.trifft(l, px, ny):
                vy = 0.0
            else:
                py = ny
        else:
            for ty in range(int(py // T), int(ny // T) + 1):
                if ty * T < py - 0.5:
                    continue
                for tx in range(int((px - P.BREIT / 2) // T), int((px + P.BREIT / 2 - 0.01) // T) + 1):
                    if (l.fest(tx, ty) or (tx, ty) in l.brett) and not l.fest(tx, ty - 1):
                        return ("steht", tx, ty - 1)
            py = ny
        for ty in range(int((py - P.HOCH) // T), int((py - 1) // T) + 1):
            if l.z(int(px // T), ty) == "L":
                return None
        if py > l.h * T + 60:
            return None
    return None


def plane(pfad):
    kopf, g = P.lade(pfad)
    # der Test-Spieler trägt keine Kissen und schiebt Kisten nur aus Versehen: für ihn sind Kisten einfach Stufen
    P.FEST.add("s")
    l = P.Level(kopf, [z.replace("t", ".") for z in g])
    l.glatt = kopf.get("glatt") == "1"
    ort = lambda c: next(((x, y) for y in range(l.h) for x in range(l.b) if l.z(x, y) == c), None)
    start = ort("S")
    ende = ort("Z") or (ort("K")[0] - 9, ort("K")[1])
    if l.frei:
        # schwimmen/fliegen: Entfernung zum Ziel, Wände auf Abstand halten
        def frei(x, y):
            return 0 <= x < l.b and 0 <= y < l.h and l.z(x, y) not in P.FEST and l.z(x, y) != "L"
        weg, schlange = {ende: 0.0}, [(0.0, ende)]
        while schlange:
            d, (x, y) = heapq.heappop(schlange)
            if d > weg[(x, y)]:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if not frei(nx, ny):
                    continue
                if l.z(x, y) == "=" and ny == y - 1:
                    continue                     # durch Planken kommt man nur von unten
                eng = sum(not frei(nx + a, ny + b) for a in (-1, 0, 1) for b in (-1, 0, 1))
                nah = any(l.z(nx + a, ny + b) in "AQXv" for a in (-1, 0, 1) for b in (-1, 0, 1))
                niedrig = not frei(nx, ny - 1) and not frei(nx, ny + 1)
                gegen = (l.z(nx, ny) == "<" and x > nx) or (l.z(nx, ny) == ">" and x < nx)     # gegen die Strömung
                k = d + 1.0 + (5.0 if gegen else 0.0) + eng * 0.25 + (4.0 if nah else 0.0) + (15.0 if niedrig else 0.0)
                if k < weg.get((nx, ny), 1e9):
                    weg[(nx, ny)] = k
                    heapq.heappush(schlange, (k, (nx, ny)))
        return {"frei": True, "ende": ende, "weg": {f"{x},{y}": round(d, 2) for (x, y), d in weg.items()}, "start": start}
    # von jeder Kachel aus rechnen, auf der man stehen könnte (ein Gegner schubst einen überallhin)
    offen = [("s", x, y) for y in range(l.h - 1) for x in range(l.b) if not l.fest(x, y) and (l.fest(x, y + 1) or (x, y + 1) in l.brett)]
    kanten, da, nach = {}, set(offen), {}
    while offen:
        z = offen.pop()
        for ziel, zug, k in zuege(l, *z):
            kanten.setdefault(ziel, []).append((z, zug, k))
            nach.setdefault(z, []).append(ziel)
            if ziel not in da:
                da.add(ziel)
                offen.append(ziel)
    echt, offen = {("s", *start)}, [("s", *start)]      # von links aus wirklich erreichbar
    while offen:
        for ziel in nach.get(offen.pop(), []):
            if ziel not in echt:
                echt.add(ziel)
                offen.append(ziel)
    weg, plan = {}, {}
    schlange = [(0.0, i, z) for i, z in enumerate(da) if z[0] == "s" and abs(z[1] - ende[0]) <= 1 and z[2] == ende[1]]
    for d, _, z in schlange:
        weg[z] = 0.0
    n = len(schlange)
    while schlange:
        d, _, z = heapq.heappop(schlange)
        if d > weg[z]:
            continue
        for von, zug, k in kanten.get(z, []):
            if d + k < weg.get(von, 1e9):
                weg[von] = d + k
                plan[von] = zug[:5] + [z[1], z[2], z[0]]
                n += 1
                heapq.heappush(schlange, (d + k, n, von))
    tot = sorted({(z[1], z[2]) for z in echt if z not in weg})
    return {"frei": False, "ende": ende, "start": start, "plan": {f"{a},{x},{y}": v for (a, x, y), v in plan.items()},
            "weg": {f"{a},{x},{y}": round(d, 2) for (a, x, y), d in weg.items()}, "tot": tot}


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf8")
    e = plane(sys.argv[1])
    json.dump(e, open(sys.argv[2], "w", encoding="utf8"))
    s = e["start"]
    print(sys.argv[1], "Kosten ab Start", e["weg"].get(f"{s[0]},{s[1]}" if e["frei"] else f"s,{s[0]},{s[1]}"), "" if e["frei"] else f"{len(e['plan'])} Kacheln, Sackgassen: {[t for t in e['tot']][:14]} ({len(e['tot'])})")
