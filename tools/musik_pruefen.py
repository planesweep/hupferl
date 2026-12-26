"""Misst nach, was tools/musik.py gerechnet hat. Ersetzt keine Ohren, findet aber alles, was man messen kann.

    python tools/musik_pruefen.py            # Noten, Stimmung der Instrumente und fertige Dateien
    python tools/musik_pruefen.py noten      # nur die Noten (geht sofort, ohne zu rechnen)
    python tools/musik_pruefen.py noten 3    # nur Stück 3, mit allen Fundstellen
    python tools/musik_pruefen.py stimmung   # trifft jedes Instrument seinen Ton?
    python tools/musik_pruefen.py dateien    # Lautheit, Spitzen, Schleife, Klangfarbe, Dichte
Endet mit "FEHLER", wenn eine Grenze gerissen ist."""
import subprocess
import sys
import wave
from collections import Counter

import numpy as np

import musik as M
import musik_klang as K
from musik_klang import RATE

FEHLER = []


def pruefe(ok, text):
    if not ok:
        FEHLER.append(text)
    return "" if ok else "  <-- FEHLER"


# ---------------------------------------------------------------- Noten

def schwere_schlaege(s, takt):
    return [0, 3] if s.laenge(takt) == 6 else [0, 2]


def noten(nummern, genau=False):
    """Passt die Melodie auf den schweren Schlägen zum Akkord? Reibt sich irgendwo etwas aus Versehen?"""
    print("Noten: Melodie auf schweren Schlägen = Akkordton | gehaltene fremde Töne | Reibung Melodie gegen Begleitung")
    for nr in nummern:
        s = M.STUECKE[nr]()
        tonal = [sp for sp in s.spuren if sp.instrument not in K.OHNE_TON and not sp.name.startswith("Auftakt")]
        gut = schlecht = 0
        fremde, reibung, gesamt = Counter(), 0, 0
        for sp in tonal:
            for b, d, n, v, mehr in sp.noten:
                if b < 0 or "biegung" in mehr:
                    continue
                t = s.takt_bei(b)
                a = s.akkord(b)
                if sp.melodie and min(abs(b - s.start(t) - x) for x in schwere_schlaege(s, t)) < 1e-6:
                    if n % 12 in a.toene or n % 12 == a.bass:
                        gut += 1
                    else:
                        schlecht += 1
                        if genau:
                            print(f"   {sp.name}, Takt {t}: Ton {n % 12} nicht in {a.name}")
                # lange Töne, die in einen anderen Akkord hineinhängen oder von Anfang an fremd sind
                for x in np.arange(b, b + d - 0.05, 0.25):
                    c = s.akkord(x)
                    if d * 60 / s.tempo >= 0.5 and n % 12 not in c.toene and n % 12 != c.bass and x - b >= 0.5:
                        fremde[(sp.name, s.takt_bei(x), c.name, n % 12)] += 1
        # Raster aus Viertelschlägen: Melodietöne gegen alles, was gleichzeitig liegt
        raster = {}
        for sp in tonal:
            for b, d, n, v, mehr in sp.noten:
                if b >= 0 and "biegung" not in mehr:
                    for i in range(int(np.ceil(b * 4 - 1e-6)), int(np.ceil((b + d) * 4 - 0.2))):
                        raster.setdefault(i, []).append((n, sp.melodie, sp.name))
        stellen = Counter()
        for i, liste in raster.items():
            a = s.akkord(i / 4)
            for n, melodie, name in liste:
                if melodie:
                    gesamt += 1
                    reibt = [m for m, _, na in liste if (m - n) % 12 in (1, 11) and na != name]
                    # im Akkord selbst enthaltene Halbtöne (verminderte None, Bassvorhalt) sind gewollt
                    if reibt and not (n % 12 in a.toene and all(m % 12 in a.toene or m % 12 == a.bass for m in reibt)):
                        reibung += 1
                        stellen[(name, s.takt_bei(i / 4), a.name, n % 12)] += 1
        q, r = gut / max(1, gut + schlecht), reibung / max(1, gesamt)
        f = sum(fremde.values())
        print(f"  {nr} {s.name:15s} {gut:3d} von {gut + schlecht:3d} ({q:.0%}) | {f:3d} | {r:.1%}"
              + pruefe(q >= 0.94, f"{s.name}: Melodie passt nicht zum Akkord") + pruefe(f <= 8, f"{s.name}: {f} gehaltene fremde Töne")
              + pruefe(r <= 0.10, f"{s.name}: zu viel Reibung"))
        if genau:
            for k, v in fremde.most_common(25):
                print("   fremd  ", k, v)
            for k, v in stellen.most_common(25):
                print("   reibt  ", k, v)


# ---------------------------------------------------------------- Stimmung

def stimmung():
    """Grundton jedes Instruments aus dem Spektrum bestimmen, Abweichung in Cent"""
    print("Stimmung (Cent neben dem Soll):", end=" ")
    lagen = {"tuba": 33, "baesse": 38, "zupfbass": 33, "pedal": 36, "pauke": 40, "posaune": 55, "fagott": 50, "chor_oh": 57, "spieluhr": 83, "glockenspiel": 86,
             "xylofon": 80, "okarina": 82, "trompete": 74, "streicher": 76, "zittern": 67, "glocke": 54}
    for name, f in K.INSTRUMENTE.items():
        if name in K.OHNE_TON:
            continue
        n = lagen.get(name, 62)
        abw = []
        for ton in (n, n + 5):
            y = f(ton, 2.0, 0.8, 0)[:, :].sum(1)
            y = y[int(0.35 * RATE):int(1.9 * RATE)]
            m = 1 << 19
            sp = np.abs(np.fft.rfft(y * np.hanning(len(y)), m))
            fr = np.fft.rfftfreq(m, 1 / RATE)
            soll = K.hz(ton)
            # Mittelpunkt der Energie um den Grundton, ein Viertelton in jede Richtung
            w = (fr > soll * 2 ** (-0.7 / 12)) & (fr < soll * 2 ** (0.7 / 12))
            abw.append(1200 * np.log2((fr[w] * sp[w] ** 2).sum() / (sp[w] ** 2).sum() / soll))
        x = max(abw, key=abs)
        print(f"{name} {x:+.0f}{pruefe(abs(x) <= 14, f'{name} ist verstimmt: {x:+.0f} Cent')}", end=", ")
    print()


# ---------------------------------------------------------------- Dateien

def lade(name):
    if name.endswith(".wav"):
        with wave.open(str(M.ZIEL / name)) as w:
            n, r, c = w.getnframes(), w.getframerate(), w.getnchannels()
            x = np.frombuffer(w.readframes(n), "<i2").reshape(-1, c).astype(float) / 32768
        if c == 1:
            x = np.repeat(x, 2, axis=1)
        if r != RATE:
            m = round(len(x) * RATE / r)
            sp = np.fft.rfft(x, axis=0)
            voll = np.zeros((m // 2 + 1, 2), complex)
            voll[:len(sp)] = sp[:m // 2 + 1]
            x = np.fft.irfft(voll, m, axis=0) * m / n
        return x
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", "-v", "error", "-i", str(M.ZIEL / name), "-f", "f32le", "-ac", "2", "-ar", str(RATE), "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, "<f4").reshape(-1, 2).astype(float)


def spitze(x):
    """Höchste Spitze zwischen den Abtastwerten (4-fach), in dBFS"""
    laut = 0.0
    for i in range(0, len(x), 1 << 18):
        y = x[max(0, i - 512):i + (1 << 18) + 512]
        sp = np.fft.rfft(y, axis=0)
        voll = np.zeros((len(y) * 2 + 1, 2), complex)
        voll[:len(sp)] = sp
        z = np.fft.irfft(voll, len(y) * 4, axis=0) * 4
        laut = max(laut, np.abs(z[1024:-1024]).max())
    return 20 * np.log10(laut + 1e-9)


BAENDER = ((30, 90), (90, 200), (200, 500), (500, 1200), (1200, 3000), (3000, 6000), (6000, 14000))


def farbe(x):
    """Anteil der Bänder in dB gegen die Summe"""
    m = x.mean(1)
    n = 8192
    fenster = np.hanning(n)
    s = np.zeros(n // 2 + 1)
    for i in range(0, len(m) - n, n):
        s += np.abs(np.fft.rfft(m[i:i + n] * fenster)) ** 2
    f = np.fft.rfftfreq(n, 1 / RATE)
    return [10 * np.log10(s[(f >= u) & (f < o)].sum() / s.sum() + 1e-9) for u, o in BAENDER]


def einsaetze(x):
    """Anschläge je Sekunde: wie dicht ist es? (Zunahme der Energie in 24 Bändern)"""
    m = x.mean(1)
    n, h = 1024, 256
    fr = np.lib.stride_tricks.sliding_window_view(m, n)[::h] * np.hanning(n)
    s = np.abs(np.fft.rfft(fr, axis=1))
    g = np.unique(np.geomspace(2, 400, 25).astype(int))
    b = np.stack([s[:, u:o].sum(1) for u, o in zip(g, g[1:])], 1)
    b = np.log(b + 1e-3 * b.mean())
    fluss = np.maximum(0, b[3:] - b[:-3]).mean(1)
    lok = np.convolve(fluss, np.ones(43) / 43, "same")
    spitzen = (fluss[1:-1] > fluss[:-2]) & (fluss[1:-1] >= fluss[2:]) & (fluss[1:-1] > lok[1:-1] * 1.25 + 0.015)
    return spitzen.sum() / (len(m) / RATE), fluss.mean()


def werte_import(name):
    t = (M.ZIEL / (name + ".import")).read_text(encoding="utf-8")
    z = dict(l.split("=", 1) for l in t.splitlines() if "=" in l)
    return z["loop"] == "true", float(z["loop_offset"])


def dateien(nummern):
    alt = {}
    print("Zum Vergleich, die alte Musik:")
    for name in ("music_1.wav", "music_4.wav", "music_7.wav"):
        x = lade(name)
        alt[name] = K.lautheit(x)
        print(f"  {name:22s} {alt[name]:6.1f} LUFS, {einsaetze(x)[0]:.1f} Anschläge/s, Farbe " + " ".join(f"{v:4.0f}" for v in farbe(x)))
    print("Farbe = dB in den Bändern " + ", ".join(f"{u}-{o}" for u, o in BAENDER) + " Hz")
    laut = {1: [], 2: [], 3: []}
    summe_mb = 0
    for nr in nummern:
        lagen = [lade(f"music_boss{nr}_{l}.ogg") for l in M.LAGEN]
        mb = sum((M.ZIEL / f"music_boss{nr}_{l}.ogg").stat().st_size for l in M.LAGEN) / 1e6
        summe_mb += mb
        ganz, ab = zip(*(werte_import(f"music_boss{nr}_{l}.ogg") for l in M.LAGEN))
        gleich = len({len(x) for x in lagen}) == 1 and len(set(ab)) == 1 and all(ganz)
        z = round(ab[0] * RATE)
        print(f"{nr} {M.STUECKE[nr]().name}: {len(lagen[0]) / RATE:.2f} s, Schleife ab {ab[0]:.1f} s = {(len(lagen[0]) - z) / RATE:.1f} s, {mb:.1f} MB" + pruefe(gleich, f"Stück {nr}: Lagen verschieden lang oder ohne Schleife"))
        x = np.zeros_like(lagen[0])
        dichte = []
        for l in M.LAGEN:
            x = x + lagen[l - 1]
            teil = x[z:]
            lu, sp, (d, fl), fa = K.lautheit(teil), spitze(x), einsaetze(teil), farbe(teil)
            laut[l].append(lu)
            dichte.append((d, fl))
            # Naht: das Stück vor dem Ende und das Stück vor dem Rücksprung müssen dasselbe sein, und der Sprung darf nicht größer sein als sonst
            sprung = np.abs(x[z] - x[-1]).max()
            normal = np.percentile(np.abs(np.diff(teil, axis=0)).max(1), 99)
            a, b = x[z - 4410:z], x[-4410:]
            gleichheit = 20 * np.log10(np.sqrt(((a - b) ** 2).mean() / (b ** 2).mean()) + 1e-9)
            seite = 10 * np.log10(((teil[:, 0] - teil[:, 1]) ** 2).mean() / ((teil[:, 0] + teil[:, 1]) ** 2).mean() + 1e-9)
            print(f"  Phase {l}: {lu:6.1f} LUFS, Spitze {sp:5.1f} dB, {d:4.1f} Anschläge/s (Fluss {fl:.3f}), Seite/Mitte {seite:4.0f} dB, Naht Sprung {sprung:.4f} (sonst bis {normal:.4f}), "
                  f"Unterschied {gleichheit:4.0f} dB, Farbe " + " ".join(f"{v:4.0f}" for v in fa)
                  + pruefe(sp <= 0.0, f"Stück {nr} Phase {l}: übersteuert ({sp:.1f} dB)")
                  + pruefe(sprung <= max(normal, 0.004) and gleichheit < -12, f"Stück {nr} Phase {l}: Naht hörbar")
                  + pruefe(10 * np.log10(10 ** (fa[0] / 10) + 10 ** (fa[1] / 10)) < -1.2, f"Stück {nr} Phase {l}: nur Mulm")
                  + pruefe(fa[5] < fa[4] + 1 and fa[5] < -8, f"Stück {nr} Phase {l}: schrill zwischen 3 und 6 kHz"))
        pruefe(laut[3][-1] - laut[1][-1] >= 2.5 and dichte[2][1] > dichte[0][1], f"Stück {nr}: Phase 3 ist nicht deutlich größer als Phase 1")
    for l in M.LAGEN:
        s = max(laut[l]) - min(laut[l])
        print(f"Phase {l}: {min(laut[l]):.1f} bis {max(laut[l]):.1f} LUFS" + pruefe(s <= 3.0, f"Phase {l}: Stücke verschieden laut"))
    for name in [f"music_sieg{n}.ogg" for n in range(1, 8)] + ["music_vorboss.ogg"]:
        x = lade(name)
        summe_mb += (M.ZIEL / name).stat().st_size / 1e6
        print(f"  {name:20s} {len(x) / RATE:5.1f} s, {K.lautheit(x):6.1f} LUFS, Spitze {spitze(x):5.1f} dB" + pruefe(spitze(x) <= 0.0, name + " übersteuert"))
    for name in [f"boss_bruell{n}.wav" for n in range(1, 7)] + ["boss_stampf.wav", "boss_wende.wav", "shake.wav", "boss_down.wav", "goal.wav"]:
        x = lade(name)
        print(f"  {name:20s} {len(x) / RATE:5.1f} s, {K.lautheit(x):6.1f} LUFS, Spitze {spitze(x):5.1f} dB, Farbe " + " ".join(f"{v:4.0f}" for v in farbe(np.concatenate([x, np.zeros((8192, 2))]))))
    print(f"Alle neuen Dateien zusammen {summe_mb:.1f} MB" + pruefe(summe_mb < 45, "zu groß"))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    worte = [a for a in sys.argv[1:] if not a.isdigit()]
    nummern = [int(a) for a in sys.argv[1:] if a.isdigit()]
    if not worte or "noten" in worte:
        noten(nummern or list(M.STUECKE), bool(nummern))
    if not worte or "stimmung" in worte:
        stimmung()
    if not worte or "dateien" in worte:
        dateien(nummern or list(M.STUECKE))
    print("FEHLER:\n  " + "\n  ".join(FEHLER) if FEHLER else "ok: alles in den Grenzen")
    sys.exit(1 if FEHLER else 0)
