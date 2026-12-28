"""Prüft Level-Dateien, ohne das Spiel zu starten: python tools/pruefe_level.py [levels/level_01.txt ...] [--karte]

Aufbau: 18 gleich lange Zeilen, ein Start, ein Ziel oder Endgegner, drei Sternmünzen, Abstände der Checkpoints.
Wege: rechnet Sprünge mit den Werten aus scripts/player.gd (gehen, rennen, kurz und lang springen, umlenken) und sagt, welche
Fahnen, Sternmünzen, Geheimtüren und Bewohner von links aus nicht erreichbar sind. Gerechnet wird mit der normalen Figur ohne
Gegenstände. Bretter, die sich bewegen oder verschwinden, gelten als da. Kisten (s) lassen sich bis zur nächsten Wand oder Kante schieben,
Tragekissen (t) trägt man auf ihrem Stück Boden überallhin. Dazu sagt es, welche Münzen so hoch hängen, dass man Zauberstern, Feder oder
Bohne braucht, und ob vorher (höchstens 60 Spalten) so etwas kommt. --karte malt die erreichten Stellen als Text."""
import sys
from collections import deque
from pathlib import Path

T = 48.0
DT = 1 / 60
GEHEN, RENNEN, SPRUNG, RENNSPRUNG = 270.0, 390.0, 880.0, 950.0
FEDER, KISSEN, SCHWER, FALL = 1450.0, 1190.0, 2300.0, 1000.0
KLANG = set("34567890")            # Klangsteine: Boden mit Tasten
FEST = set("#?GMWHYRUaB") | KLANG   # massiv
HILFE = set("*YnamM")              # damit kommt man höher
BRETT = set("=x12")                # von unten durchspringbar
ZIELE = {"C": "Checkpoint", "Z": "Ziel", "K": "Endgegner", "+": "Sternmünze", "d": "Geheimtür", "k": "Bewohner", "h": "Herz"}
GEGNER = set("EVXJFQADNOPTcij")
BREIT, HOCH = 28.0, 44.0


def lade(pfad):
    kopf, g = {}, []
    for z in Path(pfad).read_text(encoding="utf8").replace("\r", "").split("\n"):
        if z.startswith(";"):
            t = z[1:].split("=", 1)
            if len(t) == 2 and " " not in t[0].strip():
                kopf[t[0].strip()] = t[1].strip()
        elif z:
            g.append(z)
    return kopf, g


class Level:
    def __init__(self, kopf, g):
        self.g, self.h, self.b = g, len(g), max(map(len, g))
        self.g = [z.ljust(self.b, ".") for z in g]
        self.frei = kopf.get("thema") == "wasser" or kopf.get("unterwasser") == "1" or kopf.get("fliegen") == "1"
        # Bretter, die fahren: überall dort, wo sie vorbeikommen
        self.brett = {(x, y) for y in range(self.h) for x in range(self.b) if self.g[y][x] in BRETT}
        for y in range(self.h):
            for x in range(self.b):
                c = self.g[y][x]
                if c == "~":
                    self.brett |= {(x + k, y) for k in range(-1, 6)}
                elif c == "I":
                    self.brett |= {(x + k, y - n) for k in (-1, 0, 1) for n in range(5)}
                elif c == "q":
                    self.brett |= {(x + k, y + 2) for k in (-1, 0, 1)} | {(x + k, y - 3) for k in (-1, 0, 1)} | {(x + s * 3 + k, y) for s in (-1, 1) for k in (-1, 0, 1)}
        # Tragekissen: überall auf demselben ebenen Stück Boden darf man federn
        self.trag, self.kiste = set(), set()
        for y in range(self.h):
            for x in range(self.b):
                if self.g[y][x] in "st":
                    for r in (-1, 1):
                        nx = x
                        while 0 <= nx < self.b and not self.fest(nx, y) and y + 1 < self.h and (self.fest(nx, y + 1) or self.g[y + 1][nx] == "="):
                            (self.trag if self.g[y][x] == "t" else self.kiste).add((nx, y))
                            nx += r
        self.brett |= self.kiste
        self.wind, self.windfuss = {}, {}
        for y in range(self.h):
            for x in range(self.b):
                if self.g[y][x] == "!":
                    n = 0
                    while n < 8 and y - n >= 0 and self.g[y - n][x] != "#":
                        self.wind[(x, y - n)] = y - 7 if y - 7 > y - n - 99 else 0
                        n += 1
                    for k in range(n):
                        self.wind[(x, y - k)] = y - n + 1
                        self.windfuss[(x, y - k)] = (y + 1) * T

    def z(self, x, y):
        if x < 0 or x >= self.b:
            return "#"
        if y < 0 or y >= self.h:
            return "."
        return self.g[y][x]

    def fest(self, x, y):
        return self.z(x, y) in FEST


def trifft(l, px, py):
    """Steckt der Kasten der Figur (Füße bei px, py) in etwas Festem?"""
    for ty in range(int((py - HOCH) // T), int((py - 0.01) // T) + 1):
        for tx in range(int((px - BREIT / 2) // T), int((px + BREIT / 2 - 0.01) // T) + 1):
            if l.fest(tx, ty):
                return True
    return False


def flug(l, x, y, vx, vy, richtung, halten, wende, beruehrt, aus_wind=False):
    """Ein Sprung oder Fall. Gibt die Kachel zurück, auf der die Figur landet, sonst None.
    aus_wind = Absprung oben aus dem Aufwind: die Füße schweben fast eine Kachel höher, und beim Steigen zählt der Wind nicht."""
    px, py, t = (x + 0.5) * T, (y + (0.2 if aus_wind else 1)) * T - 0.01, 0.0
    tempo = abs(vx)
    while t < 3.2:
        t += DT
        ziel = tempo * richtung
        if wende is not None and t > wende:
            ziel = -ziel if wende < 0.9 else 0.0
        vx += max(-1400 * DT, min(1400 * DT, ziel - vx))
        if t > halten and vy < -200 and halten < 9:
            vy *= 0.5
            halten = 99
        vy = min(vy + SCHWER * (1.15 if vy > 0 else 1.0) * DT, FALL)
        kx, ky = int(px // T), int((py - 8) // T)
        oben = l.wind.get((kx, ky))
        if oben is not None and not (aus_wind and vy < 0):
            if vy > 0 and l.windfuss[(kx, ky)] - py < vy * vy / 12800 + 30 and not l.fest(kx, int(l.windfuss[(kx, ky)] // T)):
                return None                       # zu tief und zu schnell: fällt unten durch
            if vy > 0 or ky <= oben + 1:          # wer hineinfällt, lenkt gegen und bleibt drin
                return ("wind", kx, oben)
            vy = min(vy, -430.0)
        nx = px + vx * DT
        if trifft(l, nx, py):
            vx = 0.0
        else:
            px = nx
        ny = py + vy * DT
        if vy < 0:
            if trifft(l, px, ny):
                vy = 0.0
            else:
                py = ny
        else:
            reihe, neu = int(py // T), int(ny // T)
            for ty in range(reihe, neu + 1):
                if ty * T < py - 0.5:
                    continue
                for tx in range(int((px - BREIT / 2) // T), int((px + BREIT / 2 - 0.01) // T) + 1):
                    if l.fest(tx, ty) or (tx, ty) in l.brett:
                        if not l.fest(tx, ty - 1):
                            return ("steht", tx, ty - 1)
            py = ny
        for ty in range(int((py - HOCH) // T), int((py - 1) // T) + 1):
            c = l.z(int(px // T), ty)
            if c == "L":
                return None
            if c != ".":
                beruehrt.add((int(px // T), ty))
        if py > l.h * T + 60:
            return None
    return None


def wege(l):
    sx, sy = next((x, y) for y in range(l.h) for x in range(l.b) if l.g[y][x] == "S")
    beruehrt, da, offen = set(), set(), deque()
    if l.frei:
        # schwimmen und fliegen: überall hin, wo Platz ist
        offen.append((sx, sy))
        while offen:
            x, y = offen.popleft()
            if (x, y) in da or l.z(x, y) in FEST or l.z(x, y) == "L" or not (0 <= y < l.h):
                continue
            da.add((x, y))
            beruehrt.add((x, y))
            offen.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
        return da, beruehrt

    def dazu(erg):
        if erg and erg[1:] not in da and 0 <= erg[1] < l.b:
            da.add(erg[1:])
            offen.append(erg)
    dazu(("steht", sx, sy))
    while offen:
        art, x, y = offen.popleft()
        beruehrt |= {(x, y), (x, y - 1)} if l.z(x, y - 1) not in FEST else {(x, y)}
        if art == "steht":
            c = l.z(x, y)
            if (x, y + 1) in l.kiste:
                dazu(("steht", x, y + 1))      # die Kiste steht immer nur an einer Stelle, daneben ist Boden
            if (x, y) in l.trag:
                for r in (-1, 0, 1):
                    for v in (120.0, GEHEN, RENNEN):
                        for w in (None, 0.6):
                            dazu(flug(l, x, y, r * v, -FEDER, r, 99, w, beruehrt))
            if c in "^p":
                for r in (-1, 0, 1):
                    for v in (120.0, GEHEN, RENNEN):
                        for w in (None, 0.6):
                            dazu(flug(l, x, y, r * v, -(FEDER if c == "^" else KISSEN), r, 99, w, beruehrt))
            if (x, y) in l.wind:
                dazu(("wind", x, l.wind[(x, y)]))
            for r in (-1, 1):
                nx = x + r
                if not l.fest(nx, y) and 0 <= nx < l.b:
                    if l.fest(nx, y + 1) or (nx, y + 1) in l.brett:
                        dazu(("steht", nx, y))
                    else:
                        for v in (60.0, GEHEN):
                            dazu(flug(l, nx, y, r * v, 0.0, r, 99, None, beruehrt))
        for r in (-1, 1):
            for v, s in ((GEHEN, SPRUNG), (RENNEN, RENNSPRUNG), (90.0, SPRUNG)):
                if v == RENNEN and not all(l.fest(x - r * k, y + 1) or (x - r * k, y + 1) in l.brett for k in (1, 2)):
                    s, v = SPRUNG, 330.0        # kein Platz für Anlauf
                for halten in (99, 0.10):
                    for wende in (None, 0.35, 0.95):
                        dazu(flug(l, x, y, r * v, -s, r, halten, wende, beruehrt, art == "wind"))
    return da, beruehrt


def pruefe(pfad, karte=False):
    kopf, g = lade(pfad)
    l = Level(kopf, g)
    alles = "".join(l.g)
    fehler, warnung = [], []
    if l.h != 18:
        fehler.append(f"{l.h} Zeilen statt 18")
    if len({len(z) for z in g}) != 1:
        fehler.append("Zeilen verschieden lang")
    if alles.count("S") != 1:
        fehler.append(f"{alles.count('S')} Starts")
    boss = "K" in alles
    if (alles.count("Z") != 1) if not boss else alles.count("K") != 1:
        fehler.append("genau ein Ziel (Z) oder ein Endgegner (K) nötig")
    if alles.count("+") != 3:
        fehler.append(f"{alles.count('+')} Sternmünzen statt 3")
    orte = {c: sorted((x, y) for y in range(l.h) for x in range(l.b) if l.g[y][x] == c) for c in set(alles)}
    ende = (orte.get("Z") or orte.get("K") or [(l.b, 14)])[0][0]
    fahnen = [orte["S"][0][0]] + [x for x, _ in orte.get("C", [])] + [ende - (13 if boss else 0)]
    for a, b in zip(fahnen, fahnen[1:]):
        if b - a > 80:
            warnung.append(f"{b - a} Spalten ohne Checkpoint ({a} bis {b})")
    da, beruehrt = wege(l)
    for c, name in ZIELE.items():
        for x, y in orte.get(c, []):
            if not any((x + dx, y + dy) in beruehrt for dx in ((0,) if c in "+h" else (-1, 0, 1)) for dy in (0,)):
                (fehler if c in "CZK+d" else warnung).append(f"{name} bei Spalte {x}, Zeile {y} nicht erreichbar")
    hoch = sorted((x, y) for x, y in orte.get("o", []) if (x, y) not in beruehrt) if not l.frei else []
    gruppen = []
    for x, y in hoch:
        if gruppen and x - gruppen[-1][-1][0] <= 6:
            gruppen[-1].append((x, y))
        else:
            gruppen.append([(x, y)])
    for m in gruppen:
        if not any(m[0][0] - 60 <= x <= m[-1][0] for c in HILFE for x, _ in orte.get(c, [])):
            warnung.append(f"{len(m)} Münzen bei Spalte {m[0][0]} bis {m[-1][0]} hängen zu hoch, und vorher gibt es nichts, was hilft")
    weit = max(x for x, _ in da)
    if weit < ende - 2:
        fehler.append(f"Weg endet bei Spalte {weit}, Ziel bei {ende}")
    n = sum(alles.count(c) for c in GEGNER)
    print(f"{Path(pfad).name:14s} {kopf.get('name', '?'):22s} {l.b:4d} Spalten, {n:3d} Gegner ({n * 27 / l.b:.1f} je Bild), {alles.count('o'):3d} Münzen, "
          f"Fahnen {[x for x, _ in orte.get('C', [])]}, Sternmünzen {orte.get('+', [])}  {'ok' if not fehler else 'FEHLER'}")
    for f in fehler:
        print("   FEHLER ", f)
    for w in warnung:
        print("   Hinweis", w)
    if karte:
        for y in range(l.h):
            print("   " + "".join("*" if l.g[y][x] == "." and (x, y) in da else l.g[y][x] for x in range(l.b)))
    return not fehler


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf8")
    dateien = [a for a in sys.argv[1:] if not a.startswith("--")] or sorted(str(p) for p in (Path(__file__).resolve().parent.parent / "levels").glob("[lk]*l*.txt"))
    gut = [pruefe(d, "--karte" in sys.argv) for d in dateien]
    sys.exit(0 if all(gut) else 1)
