"""Das Orchester für tools/musik.py: alle Instrumente, der Hall und die Lautheitsmessung, gerechnet mit numpy.

Jedes Instrument ist eine Funktion  (ton, dauer, staerke, nr) -> Stereo-Feld:
  ton      MIDI-Nummer (60 = c'), bei Trommeln der Grundton des Stücks
  dauer    Sekunden bis zum Loslassen, der Ausklang kommt dazu
  staerke  0..1, macht lauter UND heller
  nr       Fassung (0, 1, 2 ...), damit nie zweimal genau derselbe Ton klingt
Töne aus Streichern, Blech, Chor und Orgel lesen aus Klangtafeln: je Ton acht Schwingungen von dumpf bis hell,
zwischen denen eine Hüllkurve wandert. Das ist ein Filter, der sich bewegt, nur viel schneller zu rechnen."""
import zlib
from functools import lru_cache

import numpy as np

RATE = 44100
TAFEL = 4096
STUFEN = 8
F4 = np.float32


def hz(ton):
    return 440.0 * 2 ** ((ton - 69) / 12)


def wuerfel(*was):
    """Zufall, der bei jedem Lauf gleich ausfällt"""
    return np.random.default_rng(zlib.crc32(repr(was).encode()))


def zeit(n):
    return np.arange(n, dtype=np.float64) / RATE


def stereo(x, mitte=0.0):
    w = (mitte + 1) * np.pi / 4
    return np.stack([x * np.cos(w) * 1.414, x * np.sin(w) * 1.414], axis=1).astype(F4)


def tief(f, grenze, steil=2.4):
    return 1.0 / (1.0 + (f / grenze) ** steil)


def berg(f, mitte, breite):
    return 1.0 / (1.0 + ((f - mitte) / (breite * 0.5)) ** 2)


# ---------------------------------------------------------------- Klangtafeln
# je Instrument: Stärke der Obertöne k (Frequenz f) bei Helligkeit s = 0 (dumpf) bis 7 (grell)

def _streicher(k, f, s):
    korpus = 0.75 + 0.5 * berg(f, 290, 150) + 0.6 * berg(f, 500, 220) + 0.45 * berg(f, 1150, 500) + 0.30 * berg(f, 2500, 1200)
    return k ** -1.0 * korpus * tief(f, 520 * 2 ** (s * 0.52), 2.2) * tief(f, 8500, 5)


def _blech(formant, grenze):
    def spek(k, f, s):
        return k ** -0.45 * (0.6 + 0.8 * berg(f, formant, formant * 0.9)) * tief(f, grenze * 2 ** (s * 0.56), 2.8) * tief(f, 7500, 5)
    return spek


def _chor(formanten):
    def spek(k, f, s):
        mund = 0.035 + sum(g * berg(f, m, b) for m, g, b in formanten)
        return k ** -0.75 * mund * tief(f, 900 * 2 ** (s * 0.45), 2.0) * tief(f, 7000, 5)
    return spek


def _prinzipal(k, f, s):
    return np.where(k <= 9, k ** -1.35, 0) * tief(f, 5200, 3)


def _zunge(k, f, s):
    # Orgel-Trompete im Pedal
    return k ** -0.7 * (0.5 + berg(f, 700, 700)) * tief(f, 2600, 2.6)


def _fagott(k, f, s):
    return k ** -0.9 * (0.15 + 1.3 * berg(f, 470, 260) + 0.5 * berg(f, 1180, 420)) * tief(f, 1100 * 2 ** (s * 0.25), 2.6)


def _troete(k, f, s):
    # Kindertröte: näselt
    return k ** -0.5 * np.where(k % 2 == 1, 1.0, 0.45) * (0.12 + berg(f, 1050, 420) + 0.55 * berg(f, 2100, 600)) * tief(f, 3600, 4)


def _okarina(k, f, s):
    return np.select([k == 1, k == 2, k == 3], [1.0, 0.07, 0.04], 0.0)


AH = [(620, 1.0, 170), (1060, 0.55, 190), (2350, 0.16, 320), (2800, 0.13, 350)]
OH = [(420, 1.0, 140), (780, 0.42, 170), (2300, 0.07, 320), (2700, 0.05, 350)]
SPEKTREN = {
    "streicher": _streicher, "horn": _blech(480, 300), "posaune": _blech(560, 380), "trompete": _blech(1200, 560),
    "tuba": _blech(250, 190), "ah": _chor(AH), "oh": _chor(OH), "prinzipal": _prinzipal, "zunge": _zunge,
    "fagott": _fagott, "troete": _troete, "okarina": _okarina,
}


@lru_cache(maxsize=900)
def tafel(klang, ton):
    """(STUFEN, TAFEL + 1) Werte, eine Schwingung je Stufe. Stufe 5 hat Lautstärke 1."""
    f0 = hz(ton)
    k = np.arange(1, max(2, min(int(RATE * 0.42 / f0), 420)) + 1, dtype=np.float64)
    w = wuerfel("tafel", klang)
    # Blech: Obertöne gleichzeitig (schnarrt), sonst durcheinander (weich)
    streu = 1.9 if klang in ("horn", "posaune", "trompete", "tuba", "zunge", "troete") else 2 * np.pi
    phase = w.uniform(0, streu, 420)[:len(k)]
    aus = np.zeros((STUFEN, TAFEL + 1), F4)
    for s in range(STUFEN):
        a = SPEKTREN[klang](k, k * f0, float(s))
        sp = np.zeros(TAFEL // 2 + 1, complex)
        sp[1:len(k) + 1] = a * np.exp(1j * phase)
        y = np.fft.irfft(sp, TAFEL) * TAFEL * 0.5
        aus[s, :TAFEL] = y
        aus[s, TAFEL] = y[0]
    return aus / np.sqrt((aus[5, :TAFEL] ** 2).mean())


def lies(t, stufe, phase):
    """Klangtafel lesen: zwischen den Punkten und zwischen den Stufen wird überblendet"""
    p = (phase - np.floor(phase)) * TAFEL
    i = np.minimum(p.astype(np.int32), TAFEL - 1)
    r = (p - i).astype(F4)
    s = np.clip(stufe, 0, STUFEN - 1.001)
    l = np.asarray(s).astype(np.int32)
    q = (s - l)
    q = q.astype(F4) if isinstance(q, np.ndarray) else F4(q)
    flach = t.ravel()
    b = l * (TAFEL + 1) + i
    u = flach[b]
    u = u + (flach[b + 1] - u) * r
    b = b + TAFEL + 1
    v = flach[b]
    v = v + (flach[b + 1] - v) * r
    return u + (v - u) * q


# ---------------------------------------------------------------- Rauschen

@lru_cache(maxsize=40)
def rauschband(unten, oben, nr=0, sekunden=9):
    """Rauschen zwischen zwei Frequenzen, Lautstärke 1"""
    n = sekunden * RATE
    sp = np.fft.rfft(wuerfel("rauschen", unten, oben, nr).normal(size=n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    f[0] = 1e-3
    sp *= tief(f, oben, 5) * (1 - tief(f, unten, 5))
    y = np.fft.irfft(sp, n)
    return (y / np.sqrt((y ** 2).mean())).astype(F4)


def rausch(n, unten, oben, w):
    y = rauschband(unten, oben)
    i = int(w.integers(0, len(y) - n)) if n < len(y) else 0
    return np.resize(y[i:], n)


def wandern(n, w, tempo, tiefe):
    """Langsames, zufälliges Schwanken (Hände und Lippen sind keine Maschinen)"""
    m = max(3, int(n / RATE * tempo) + 3)
    return np.interp(np.arange(n) / RATE * tempo, np.arange(m), w.normal(0, tiefe, m))


# ---------------------------------------------------------------- Gruppen aus vielen Stimmen

def gruppe(klang, ton, dauer, staerke, nr, stimmen=4, verstimmt=7.0, breite=0.7, mitte=0.0, an=0.05, ab=0.18,
           hell=(2.0, 5.0, 4.0), halten=0.85, sinken=0.5, vibrato=(5.3, 9.0, 0.25), schleifen=0.0, knurren=0.0,
           luft=(0.0, 300, 3000), biegung=None, flattern=None):
    """Mehrere Spieler auf demselben Ton. hell = Klangtafel-Stufe beim Einsatz, auf der Spitze, beim Halten.
    biegung = Tonhöhe über die Zeit in Halbtönen, flattern = (Hz, Tiefe)"""
    w = wuerfel(klang, ton, round(dauer, 3), nr)
    n = int((dauer + ab) * RATE)
    t = zeit(n)
    d = max(dauer, 0.01)
    an = min(an, d * 0.8)
    # Lautstärke: weich an, sinkt auf den Haltepegel, klingt aus
    e = np.clip(t / an, 0, 1)
    e = e * e * (3 - 2 * e)
    e *= halten + (1 - halten) * np.exp(-np.maximum(0, t - an) / sinken)
    los = np.maximum(0, t - d)
    e *= np.exp(-los / (ab * 0.28)) * np.clip((dauer + ab - t) / (ab * 0.3), 0, 1)
    # Helligkeit
    kraft = (staerke - 0.7) * 3.2
    stufe = hell[0] + (hell[1] - hell[0]) * np.clip(t / (an * 1.3), 0, 1)
    stufe += (hell[2] - hell[1]) * (1 - np.exp(-np.maximum(0, t - an * 1.3) / 0.13))
    stufe += kraft - los / ab * 2.5
    if knurren > 0:
        # Blech: die Lippen flattern beim Anblasen
        flatter = np.sin(2 * np.pi * 27 * t + w.uniform(0, 6)) * np.exp(-t / 0.13) * knurren
        e = e * (1 + 0.45 * flatter)
        stufe = stufe + 1.6 * flatter
    if flattern:
        f = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(flattern[0] * (1 + wandern(n, w, 9, 0.25))) / RATE)
        e = e * (1 - flattern[1] * f)
    e, stufe = e.astype(F4), stufe.astype(F4)
    tab = tafel(klang, int(round(ton)))
    f0 = hz(ton)
    aus = np.zeros((n, 2), F4)
    plaetze = np.linspace(-1, 1, stimmen) if stimmen > 1 else np.zeros(1)
    w.shuffle(plaetze)
    for v in range(stimmen):
        cent = w.normal(0, verstimmt) if stimmen > 1 else 0.0
        if dauer > 0.35:
            tempo, tiefe, spaet = vibrato
            vib = np.clip((t - spaet * w.uniform(0.6, 1.4)) / 0.4, 0, 1) * tiefe * w.uniform(0.7, 1.3)
            c = cent + vib * np.sin(2 * np.pi * tempo * w.uniform(0.92, 1.08) * t + w.uniform(0, 6.3)) + wandern(n, w, 4, verstimmt * 0.35)
        else:
            c = np.full(n, cent)
        if schleifen:
            c = c - schleifen * np.exp(-t / 0.035)
        if biegung is not None:
            c = c + 100 * np.interp(t / d, np.linspace(0, 1, len(biegung)), biegung)
        phase = np.cumsum(f0 * 2 ** (c / 1200)) / RATE + w.uniform(0, 1)
        spaeter = int(abs(w.normal(0, 0.006)) * RATE) if stimmen > 1 else 0
        y = lies(tab, stufe, phase) * e
        if spaeter:
            y = np.concatenate([np.zeros(spaeter, F4), y[:-spaeter]])
        p = np.clip(mitte + breite * plaetze[v] * (1 - abs(mitte)), -1, 1)
        winkel = (p + 1) * np.pi / 4
        aus[:, 0] += y * F4(np.cos(winkel) * 1.414)
        aus[:, 1] += y * F4(np.sin(winkel) * 1.414)
    aus /= np.sqrt(stimmen)
    if luft[0] > 0:
        r = rausch(n, luft[1], luft[2], w) * e * (0.35 + 1.5 * np.exp(-t / 0.05)).astype(F4) * F4(luft[0])
        aus += stereo(r, mitte)
    return aus * F4(staerke ** 1.4)


def streicher(ton, dauer, staerke, nr, **k):
    kurz = dauer < 0.3
    werte = dict(stimmen=7, verstimmt=8, breite=0.85, an=0.02 if kurz else 0.09, ab=0.10 if kurz else 0.30,
                 hell=(3.0, 5.4, 4.4) if kurz else (2.0, 4.8, 4.4), halten=0.75 if kurz else 0.95, sinken=0.12 if kurz else 0.8,
                 vibrato=(5.6, 10, 0.2), luft=(0.10 if kurz else 0.05, 1200, 6000))
    return gruppe("streicher", ton, dauer, staerke, nr, **{**werte, **k})


def baesse(ton, dauer, staerke, nr, **k):
    """Celli und Kontrabässe, kurz und bissig oder lang"""
    kurz = dauer < 0.3
    werte = dict(stimmen=5, verstimmt=6, breite=0.4, an=0.012 if kurz else 0.05, ab=0.09 if kurz else 0.22,
                 hell=(3.6, 6.0, 4.4) if kurz else (2.8, 5.4, 4.6), halten=0.6 if kurz else 0.9, sinken=0.09 if kurz else 0.6,
                 vibrato=(5.0, 6, 0.3), luft=(0.09, 700, 4000))
    return gruppe("streicher", ton, dauer, staerke, nr, **{**werte, **k})


def zittern(ton, dauer, staerke, nr, **k):
    """Streicher-Tremolo"""
    return gruppe("streicher", ton, dauer, staerke, nr, **{**dict(stimmen=7, verstimmt=9, breite=0.95, an=0.12, ab=0.25, hell=(2.5, 4.6, 4.4),
                  halten=0.95, vibrato=(5.5, 5, 0.3), flattern=(13.5, 0.62), luft=(0.10, 1500, 6000)), **k})


def horn(ton, dauer, staerke, nr, **k):
    return gruppe("horn", ton, dauer, staerke, nr, **{**dict(stimmen=4, verstimmt=6, breite=0.5, mitte=-0.25, an=0.045, ab=0.16, hell=(1.2, 4.6, 3.6),
                  halten=0.85, sinken=0.35, vibrato=(5.0, 5, 0.4), schleifen=35, knurren=0.25), **k})


def posaune(ton, dauer, staerke, nr, **k):
    return gruppe("posaune", ton, dauer, staerke, nr, **{**dict(stimmen=4, verstimmt=6, breite=0.5, mitte=0.25, an=0.03, ab=0.13, hell=(1.5, 5.6, 4.2),
                  halten=0.80, sinken=0.3, vibrato=(5.0, 5, 0.4), schleifen=45, knurren=0.5), **k})


def trompete(ton, dauer, staerke, nr, **k):
    return gruppe("trompete", ton, dauer, staerke, nr, **{**dict(stimmen=3, verstimmt=5, breite=0.4, mitte=0.12, an=0.022, ab=0.11, hell=(1.5, 5.0, 3.8),
                  halten=0.82, sinken=0.3, vibrato=(5.6, 8, 0.3), schleifen=30, knurren=0.3), **k})


def tuba(ton, dauer, staerke, nr, **k):
    return gruppe("tuba", ton, dauer, staerke, nr, **{**dict(stimmen=2, verstimmt=4, breite=0.15, an=0.028, ab=0.10, hell=(1.8, 6.0, 4.6),
                  halten=0.7, sinken=0.25, vibrato=(4.6, 5, 0.4), schleifen=60, knurren=0.45), **k})


def chor(ton, dauer, staerke, nr, **k):
    return gruppe("ah", ton, dauer, staerke, nr, **{**dict(stimmen=9, verstimmt=11, breite=0.95, an=0.16, ab=0.38, hell=(1.5, 4.6, 4.2),
                  halten=0.95, sinken=0.8, vibrato=(5.2, 20, 0.15), schleifen=25, luft=(0.05, 700, 5000)), **k})


def chor_oh(ton, dauer, staerke, nr, **k):
    return gruppe("oh", ton, dauer, staerke, nr, **{**dict(stimmen=9, verstimmt=11, breite=0.95, an=0.20, ab=0.42, hell=(1.5, 4.2, 4.0),
                  halten=0.95, sinken=0.8, vibrato=(5.0, 17, 0.2), schleifen=20, luft=(0.05, 400, 3000)), **k})


def fagott(ton, dauer, staerke, nr, **k):
    return gruppe("fagott", ton, dauer, staerke, nr, **{**dict(stimmen=2, verstimmt=5, breite=0.2, mitte=-0.3, an=0.018, ab=0.08, hell=(3, 5.5, 4.5),
                  halten=0.8, vibrato=(5.2, 8, 0.2), schleifen=20), **k})


def troete(ton, dauer, staerke, nr, **k):
    """Kindertröte (Kazoo)"""
    return gruppe("troete", ton, dauer, staerke, nr, **{**dict(stimmen=2, verstimmt=9, breite=0.2, mitte=0.3, an=0.02, ab=0.06, hell=(4, 5, 5),
                  halten=0.95, vibrato=(6.3, 32, 0.12), schleifen=90, flattern=(31, 0.35), luft=(0.06, 1500, 5000)), **k})


def okarina(ton, dauer, staerke, nr, **k):
    """Kuckuck!"""
    return gruppe("okarina", ton, dauer, staerke, nr, **{**dict(stimmen=1, an=0.03, ab=0.10, vibrato=(5.5, 12, 0.15), schleifen=40,
                  luft=(0.10, 900, 4000)), **k})


def proet(ton, dauer, staerke, nr, **k):
    """Die Tuba kann es nicht halten: Prööööt!"""
    return gruppe("tuba", ton, dauer, staerke, nr, **{**dict(stimmen=2, verstimmt=14, breite=0.1, an=0.012, ab=0.06, hell=(5, 7, 6.5), halten=0.95,
                  vibrato=(7, 60, 0.05), schleifen=250, knurren=1.0, flattern=(21, 0.82), biegung=[2, 0, 1, -1.5, 0.5, -3], luft=(0.12, 300, 2000)), **k})


def orgel(ton, dauer, staerke, nr, register=((0.5, 0.8), (1, 1.0), (2, 0.75), (3, 0.34), (4, 0.42), (6, 0.18), (8, 0.16)), **k):
    """Volles Werk: jede Pfeifenreihe eine eigene Stimme, abwechselnd links und rechts"""
    w = wuerfel("orgel", ton, nr)
    ab = 0.12
    n = int((dauer + ab) * RATE)
    t = zeit(n)
    e = (np.clip(t / 0.035, 0, 1) ** 1.5 * np.clip((dauer + ab - t) / ab, 0, 1) ** 1.6).astype(F4)
    aus = np.zeros((n, 2), F4)
    for i, (fuss, laut) in enumerate(register):
        f = hz(ton) * fuss * 2 ** (w.normal(0, 2.2) / 1200)
        if f > 5200:
            continue
        y = lies(tafel("prinzipal", int(round(ton + 12 * np.log2(fuss)))), 5.0, f * t + w.uniform()) * e * F4(laut)
        # beim Einsatz spuckt jede Pfeife kurz ihre Oktave
        y += (np.sin(2 * np.pi * 2.01 * f * t) * np.exp(-t / 0.03) * 0.25 * laut).astype(F4) * e
        aus += stereo(y, (-0.55 if i % 2 else 0.55) * (0.3 if fuss <= 1 else 1.0))
    r = rausch(n, 1500, 7000, w) * (np.exp(-t / 0.02) * 0.10 + 0.006).astype(F4) * e
    return (aus * F4(0.62) + stereo(r)) * F4(staerke)


def pedal(ton, dauer, staerke, nr, **k):
    """Orgelpedal mit Zungenstimme"""
    a = orgel(ton, dauer, staerke, nr, register=((0.5, 0.7), (1, 1.0), (2, 0.5)))
    b = gruppe("zunge", ton, dauer, staerke, nr, stimmen=1, an=0.03, ab=0.10, vibrato=(5, 0, 1), hell=(3, 5, 5), halten=1.0)
    n = min(len(a), len(b))
    return a[:n] * F4(0.75) + b[:n] * F4(0.6)


# ---------------------------------------------------------------- Gezupft und angeschlagen

def teiltoene(freq, staerken, t60, n, w=None, biegung=None, schweben=0.0):
    """Summe ausklingender Sinustöne. t60 = Sekunden bis zur Stille"""
    t = zeit(n)
    y = np.zeros(n)
    verlauf = t if biegung is None else np.cumsum(biegung) / RATE
    for f, a, d in zip(freq, staerken, t60):
        if f > RATE * 0.45 or a == 0:
            continue
        ph = w.uniform(0, 0.4) if w is not None else 0.0
        h = a * np.exp(-6.9 * t / d)
        y += h * np.sin(2 * np.pi * f * verlauf + ph)
        if schweben:
            y += 0.5 * h * np.sin(2 * np.pi * f * (1 + schweben) * verlauf + ph + 1)
    y *= np.clip(t / 0.0008, 0, 1) * np.clip((n / RATE - t) / 0.03, 0, 1)
    return y


def gezupft(ton, staerke, nr, t60, stelle, hell, mitte, klick=0.05):
    f0 = hz(ton)
    k = np.arange(1, min(60, int(9000 / f0) + 2))
    w = wuerfel("zupf", ton, nr)
    a = np.sin(np.pi * k * (stelle + w.uniform(-0.02, 0.02))) / k ** 1.15 * tief(k * f0, hell * (0.5 + staerke * 0.7), 2)
    d = t60 / (1 + 0.22 * (k - 1) + (k * f0 / 3500) ** 2)
    n = int(min(t60 * 0.8, 2.5) * RATE)
    y = teiltoene(k * f0 * (1 + 0.00012 * k * k), a, d, n, w)
    y /= max(1e-6, np.abs(y).max())
    y += rausch(n, 900, 5000, w) * np.exp(-zeit(n) / 0.006) * klick
    return stereo(y * staerke ** 1.3, mitte)


def pizzicato(ton, dauer, staerke, nr, mitte=0.15, **k):
    return gezupft(ton, staerke, nr, 0.75 * (60 / ton), 0.22, 2600, mitte, 0.10)


def zupfbass(ton, dauer, staerke, nr, **k):
    y = gezupft(ton, staerke, nr, 1.9, 0.16, 1700, 0.0, 0.07)
    return np.tanh(y * 1.7).astype(F4) * F4(0.75)


def harfe(ton, dauer, staerke, nr, mitte=-0.35, **k):
    return gezupft(ton, staerke, nr, 2.6 * (60 / ton), 0.38, 3200, mitte, 0.03)


def spieluhr(ton, dauer, staerke, nr, mitte=None, **k):
    """Kamm und Walze: hell, klein und ein bisschen verstimmt"""
    w = wuerfel("spieluhr", ton, nr)
    f = hz(ton) * 2 ** (w.normal(0, 2.5) / 1200)
    n = int(2.4 * RATE)
    y = teiltoene([f, 2 * f, 3.01 * f, 6.27 * f, 9.4 * f], [1, 0.10, 0.05, 0.20 * staerke, 0.05], [2.2, 1.0, 0.7, 0.30, 0.12], n, w, schweben=0.0016)
    y += rausch(n, 2500, 8000, w) * np.exp(-zeit(n) / 0.004) * 0.10
    return stereo(y * 0.7 * staerke, w.uniform(-0.45, 0.45) if mitte is None else mitte)


def glockenspiel(ton, dauer, staerke, nr, mitte=0.3, **k):
    w = wuerfel("gspiel", ton, nr)
    f = hz(ton)
    n = int(1.8 * RATE)
    y = teiltoene([f, 2.76 * f, 5.4 * f], [1, 0.35 * staerke, 0.12 * staerke], [1.8, 0.7, 0.25], n, w)
    y += rausch(n, 3000, 9000, w) * np.exp(-zeit(n) / 0.003) * 0.06
    return stereo(y * 0.8 * staerke, mitte)


def xylofon(ton, dauer, staerke, nr, mitte=0.35, **k):
    w = wuerfel("xylo", ton, nr)
    f = hz(ton)
    n = int(0.6 * RATE)
    y = teiltoene([f, 3 * f, 9.2 * f], [1, 0.45, 0.14 * staerke], [0.50, 0.16, 0.06], n, w)
    y += rausch(n, 1200, 6000, w) * np.exp(-zeit(n) / 0.004) * 0.16
    return stereo(y * 0.9 * staerke, mitte)


def glocke(ton, dauer, staerke, nr, mitte=-0.2, **k):
    """Röhrenglocke"""
    w = wuerfel("glocke", ton, nr)
    f = hz(ton)
    n = int(4.5 * RATE)
    y = teiltoene([f, 2 * f, 2.99 * f, 4.17 * f, 5.56 * f, 7.11 * f, 8.8 * f], [0.55, 1.0, 0.62, 0.48, 0.25 * staerke, 0.14 * staerke, 0.06],
                  [4.5, 4.2, 3.0, 2.2, 1.3, 0.8, 0.5], n, w, schweben=0.0011)
    y += rausch(n, 1500, 7000, w) * np.exp(-zeit(n) / 0.005) * 0.12
    return stereo(y * 0.42 * staerke, mitte)


def amboss(ton, dauer, staerke, nr, mitte=0.4, **k):
    """Schmiede im Vulkan"""
    w = wuerfel("amboss", nr)
    n = int(0.9 * RATE)
    f = np.array([1130, 1490, 2210, 2870, 3640, 4920, 6300]) * w.uniform(0.985, 1.015)
    y = teiltoene(f, [1, 0.6, 0.7, 0.45, 0.35, 0.2, 0.12], [0.8, 0.55, 0.5, 0.35, 0.28, 0.18, 0.12], n, w)
    y += rausch(n, 1500, 8000, w) * np.exp(-zeit(n) / 0.004) * 0.5
    return stereo(y * 0.35 * staerke ** 1.2, mitte)


# ---------------------------------------------------------------- Trommeln und Bleche

def pauke(ton, dauer, staerke, nr, mitte=-0.3, daempfen=1.0, biegung=0.055, **k):
    w = wuerfel("pauke", ton, nr)
    f = hz(ton)
    n = int(1.9 * RATE)
    t = zeit(n)
    fall = f * (1 + biegung * staerke * np.exp(-t / 0.055))
    y = teiltoene([1, 1.5, 1.99, 2.44, 2.9, 3.4], np.array([1, 0.78, 0.46, 0.30, 0.2, 0.12]) * [1, 1, 1, staerke, staerke, staerke],
                  np.array([1.7, 1.3, 0.95, 0.65, 0.5, 0.35]) * daempfen, n, w, biegung=fall)
    y += rausch(n, 90, 1100, w) * np.exp(-t / 0.018) * 0.55 * staerke
    return stereo(np.tanh(y * (0.7 + 0.7 * staerke)) * staerke ** 1.2, mitte)


def _fell(f0, n, w, staerke, knall, t60, tiefe=0.9):
    t = zeit(n)
    fall = f0 * (1 + tiefe * staerke * np.exp(-t / 0.018) + 0.14 * np.exp(-t / 0.09))
    y = teiltoene([1, 1.59, 2.14, 2.65, 3.5], [1, 0.52, 0.36, 0.24, 0.12], np.array([1, 0.6, 0.42, 0.3, 0.2]) * t60, n, w, biegung=fall)
    y += rausch(n, 180, 2400, w) * np.exp(-t / 0.028) * knall * staerke
    y += rausch(n, 1500, 6500, w) * np.exp(-t / 0.007) * knall * 0.6 * staerke ** 2
    return y


def taiko(ton, dauer, staerke, nr, mitte=0.0, **k):
    """Drei große Trommeln, fast gleichzeitig. Auf den Grundton gestimmt, damit nichts reibt."""
    w = wuerfel("taiko", ton, nr)
    f = hz(ton)
    while f > 82:
        f /= 2
    while f < 46:
        f *= 2
    n = int(1.25 * RATE)
    aus = np.zeros((n, 2), F4)
    for v in range(3):
        y = _fell(f * w.uniform(0.985, 1.015), n, w, staerke, 0.55, w.uniform(0.75, 1.0))
        s = int(w.uniform(0, 0.011) * RATE) if v else 0
        aus[s:] += stereo(y, mitte + (v - 1) * 0.55)[:n - s]
    return np.tanh(aus * F4(0.50 + 0.5 * staerke)) * F4(staerke ** 1.25)


def trommel(ton, dauer, staerke, nr, mitte=0.25, **k):
    """Mittlere und kleine Trommeln für schnelle Schläge"""
    w = wuerfel("trommel", ton, nr)
    f = hz(ton)
    while f > 190:
        f /= 2
    while f < 95:
        f *= 2
    n = int(0.45 * RATE)
    y = _fell(f * w.uniform(0.98, 1.02), n, w, staerke, 0.65, 0.30, 0.5)
    return stereo(np.tanh(y * 1.1) * staerke ** 1.2, mitte + (nr % 3 - 1) * 0.35)


def grosse_trommel(ton, dauer, staerke, nr, **k):
    w = wuerfel("gran", ton, nr)
    f = hz(ton)
    while f > 60:
        f /= 2
    n = int(1.8 * RATE)
    y = _fell(f, n, w, staerke, 0.30, 1.6, 0.7)
    return stereo(np.tanh(y * 1.4) * staerke ** 1.2, 0.0)


def kleine_trommel(ton, dauer, staerke, nr, mitte=0.1, **k):
    w = wuerfel("snare", nr, round(staerke, 1))
    n = int(0.34 * RATE)
    t = zeit(n)
    y = teiltoene([186, 331, 468], [0.8, 0.5, 0.25], [0.16, 0.11, 0.08], n, w, biegung=1 + 0.25 * np.exp(-t / 0.01))
    r = rausch(n, 1100, 7500, w) * np.exp(-t / (0.030 + 0.030 * staerke)) + rausch(n, 400, 2200, w) * np.exp(-t / 0.022) * 0.5
    y = y * 0.8 + r * (0.35 + 0.35 * staerke) * np.clip(t / 0.001, 0, 1) * np.clip((0.34 - t) / 0.03, 0, 1)
    return stereo(np.tanh(y * 1.1) * staerke ** 1.35, mitte)


@lru_cache(maxsize=6)
def _blechschwingen(nr, unten, oben, anzahl, sekunden):
    """Viele schiefe Teiltöne: das Metall im Becken"""
    w = wuerfel("blech", nr, unten)
    n = int(sekunden * RATE)
    t = zeit(n)
    y = np.zeros(n)
    for f in np.exp(w.uniform(np.log(unten), np.log(oben), anzahl)):
        y += np.sin(2 * np.pi * f * t + w.uniform(0, 6.3)) * w.uniform(0.4, 1.0)
    return (y / np.sqrt(anzahl) * 1.2).astype(F4)


def becken(ton, dauer, staerke, nr, mitte=0.2, **k):
    w = wuerfel("becken", nr)
    n = int(2.6 * RATE)
    t = zeit(n)
    aus = np.zeros((n, 2), F4)
    for seite in (0, 1):
        y = rausch(n, 300, 1200, w) * 0.25 * np.exp(-6.9 * t / 1.6) + rausch(n, 1200, 3500, w) * 0.40 * np.exp(-6.9 * t / 2.8)
        y += rausch(n, 3500, 9500, w) * (0.55 * np.exp(-6.9 * t / 2.2) + 0.55 * np.exp(-t / 0.05))
        y += _blechschwingen(nr % 2, 700, 9000, 70, 3) [:n] * 0.34 * np.exp(-6.9 * t / 2.4)
        aus[:, seite] = y * np.clip(t / 0.0015, 0, 1) * np.clip((2.6 - t) / 0.3, 0, 1)
    return aus * F4(0.55 * staerke ** 1.2) * np.array([1 - mitte * 0.3, 1 + mitte * 0.3], F4)


def schwellen(ton, dauer, staerke, nr, **k):
    """Becken mit weichen Schlägeln: wächst über die ganze Dauer und bricht dann ab"""
    w = wuerfel("schwellen", nr)
    ab = 0.35
    n = int((dauer + ab) * RATE)
    t = zeit(n)
    u = np.clip(t / dauer, 0, 1)
    e = np.where(t < dauer, 1, np.exp(-(t - dauer) / (ab * 0.25)))
    aus = np.zeros((n, 2), F4)
    for seite in (0, 1):
        y = rausch(n, 300, 1500, w) * 0.30 * u ** 1.6 + rausch(n, 1500, 4500, w) * 0.45 * u ** 2.6 + rausch(n, 4500, 9500, w) * 0.50 * u ** 4
        aus[:, seite] = y * e
    return aus * F4(0.6 * staerke)


def tamtam(ton, dauer, staerke, nr, **k):
    w = wuerfel("tamtam", nr)
    n = int(5.0 * RATE)
    t = zeit(n)
    aus = np.zeros((n, 2), F4)
    for seite in (0, 1):
        y = _blechschwingen(10 + seite, 70, 420, 50, 5)[:n] * 0.55 * np.exp(-6.9 * t / 5.0)
        y += _blechschwingen(20 + seite, 420, 3200, 90, 5)[:n] * 0.50 * np.exp(-6.9 * t / 3.4) * (1 - 0.8 * np.exp(-t / 0.28))
        y += rausch(n, 700, 4200, w) * 0.16 * np.exp(-6.9 * t / 2.6) * (1 - np.exp(-t / 0.20))
        aus[:, seite] = y * np.clip(t / 0.004, 0, 1) * np.clip((5.0 - t) / 0.5, 0, 1)
    return aus * F4(0.6 * staerke)


def rassel(ton, dauer, staerke, nr, mitte=-0.4, **k):
    w = wuerfel("rassel", nr)
    n = int(0.10 * RATE)
    t = zeit(n)
    y = rausch(n, 3500, 9500, w) * np.clip(t / 0.006, 0, 1) * np.exp(-t / 0.018)
    return stereo(y * 0.5 * staerke, mitte)


def wind(ton, dauer, staerke, nr, **k):
    """Sturmbö: Rauschen, das in der Höhe auf und ab wandert"""
    w = wuerfel("wind", nr)
    n = int((dauer + 0.6) * RATE)
    t = zeit(n)
    baender = [(180, 420), (420, 850), (850, 1700), (1700, 3200)]
    lage = 1.4 + 1.3 * np.sin(np.pi * np.clip(t / dauer, 0, 1)) + wandern(n, w, 2, 0.25)
    e = np.sin(np.pi * np.clip(t / (dauer + 0.6), 0, 1)) ** 1.3
    aus = np.zeros((n, 2), F4)
    for seite in (0, 1):
        for i, (u, o) in enumerate(baender):
            aus[:, seite] += rausch(n, u, o, w) * np.clip(1 - np.abs(lage - i), 0, 1).astype(F4) * F4(0.6 ** i)
    return aus * e[:, None].astype(F4) * F4(0.6 * staerke)


INSTRUMENTE = {f.__name__: f for f in [
    streicher, baesse, zittern, horn, posaune, trompete, tuba, chor, chor_oh, fagott, troete, okarina, proet, orgel, pedal, pizzicato, zupfbass,
    harfe, spieluhr, glockenspiel, xylofon, glocke, amboss, pauke, taiko, trommel, grosse_trommel, kleine_trommel, becken, schwellen, tamtam, rassel, wind]}
OHNE_TON = {"taiko", "trommel", "grosse_trommel", "kleine_trommel", "becken", "schwellen", "tamtam", "rassel", "wind", "amboss", "proet"}


# ---------------------------------------------------------------- Raum

def hallfahne(t60, vorlauf=0.022, hell=0.42, nr=0):
    """Antwort eines großen Saals: ein paar frühe Echos, dann Rauschen, das oben schneller verklingt als unten"""
    n = int(min(t60 * 1.15, 4.6) * RATE)
    t = zeit(n)
    aus = np.zeros((n, 2))
    for seite in (0, 1):
        w = wuerfel("hall", seite, nr)
        roh = np.fft.rfft(w.normal(size=n))
        f = np.fft.rfftfreq(n, 1 / RATE)
        grenzen = [0, 180, 400, 900, 2000, 4500, 16000]
        for i in range(6):
            u, o = grenzen[i], grenzen[i + 1]
            band = roh * tief(f, o, 6) * ((1 - tief(np.maximum(f, 1e-3), u, 6)) if u else (1 - tief(np.maximum(f, 1e-3), 90, 4)))
            faktor = [0.85, 1.0, 1.0, 0.85, 0.62, hell][i]
            aus[:, seite] += np.fft.irfft(band, n) * np.exp(-6.9 * t / (t60 * faktor)) * [0.55, 0.8, 1, 0.9, 0.62, 0.32][i]
        aus[:, seite] *= np.clip(t / 0.03, 0.15, 1)
        for _ in range(9):
            i = int(w.uniform(0.004, 0.075) * RATE)
            aus[i, seite] += w.choice([-1, 1]) * 9.0 * np.exp(-i / RATE / 0.05)
    aus = np.concatenate([np.zeros((int(vorlauf * RATE), 2)), aus])
    aus[-2000:] *= np.linspace(1, 0, 2000)[:, None]
    return aus / np.sqrt((aus ** 2).sum(0)).mean()


def falten(x, fahne):
    """Hall drauf (über die Frequenzen gerechnet), Ergebnis so lang wie x"""
    n = len(x) + len(fahne)
    m = 1 << int(np.ceil(np.log2(n)))
    y = np.fft.irfft(np.fft.rfft(x, m, axis=0) * np.fft.rfft(fahne, m, axis=0), m, axis=0)
    return y[:len(x)].astype(F4)


def klangregler(x, kurve):
    """Feste Klangkurve kurve(f) -> Faktor, ohne die Zeit zu verschieben"""
    n = len(x)
    m = 1 << int(np.ceil(np.log2(n + RATE)))
    f = np.fft.rfftfreq(m, 1 / RATE)
    return np.fft.irfft(np.fft.rfft(x, m, axis=0) * kurve(f)[:, None], m, axis=0)[:n].astype(F4)


def begrenzer(x, decke, voraus=0.006, zurueck=0.12):
    """Weicher Begrenzer: gibt die Lautstärkekurve zurück (vorausschauend, deshalb ohne Knacksen)"""
    block = 64
    n = len(x) // block + 1
    spitze = np.zeros(n)
    b = np.abs(x).max(1)
    b = np.pad(b, (0, n * block - len(b)))
    spitze = b.reshape(n, block).max(1)
    soll = np.minimum(1, decke / np.maximum(spitze, 1e-9))
    v = max(1, int(voraus * RATE / block))
    rand = np.pad(soll, v, mode="edge")
    enge = np.lib.stride_tricks.sliding_window_view(rand, 2 * v + 1).min(1)
    # schnell runter, langsam wieder rauf
    g = np.empty(n)
    letzter, k = 1.0, np.exp(-block / (zurueck * RATE))
    for i in range(n):
        letzter = min(enge[i], 1 - (1 - letzter) * k)
        g[i] = letzter
    fenster = np.hanning(2 * v + 3)[1:-1]
    g = np.convolve(np.pad(g, v, mode="edge"), fenster / fenster.sum(), "valid")
    g = np.minimum(g, 1)
    return np.interp(np.arange(len(x)), (np.arange(n) + 0.5) * block, g).astype(F4)


# ---------------------------------------------------------------- Lautheit (nach ITU BS.1770, wie beim Fernsehen)

def _k_kurve(f):
    z = np.exp(-2j * np.pi * f / 48000)
    a = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z ** 2) / (1 - 1.69065929318241 * z + 0.73248077421585 * z ** 2)
    b = (1 - 2 * z + z ** 2) / (1 - 1.99004745483398 * z + 0.99007225036621 * z ** 2)
    return np.abs(a * b)


def lautheit(x, schwelle=-10.0):
    """Integrierte Lautheit in LUFS von (n, 2)-Feldern bei 44,1 kHz"""
    n = len(x)
    y = np.fft.irfft(np.fft.rfft(x, axis=0) * _k_kurve(np.minimum(np.fft.rfftfreq(n, 1 / RATE), 22000))[:, None], n, axis=0)
    p = np.concatenate([[0], np.cumsum((y ** 2).sum(1))])
    b, s = int(0.4 * RATE), int(0.1 * RATE)
    if n <= b:
        return -0.691 + 10 * np.log10(p[-1] / n + 1e-12)
    i = np.arange(0, n - b, s)
    e = (p[i + b] - p[i]) / b
    e = e[e > 10 ** (-6.93)]
    if not len(e):
        return -99.0
    e = e[e > e.mean() * 10 ** (schwelle / 10)]
    return -0.691 + 10 * np.log10(e.mean())
