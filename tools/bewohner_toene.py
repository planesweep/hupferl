"""Rechnet die Geräusche der Bewohner nach sounds/bewohner/. Braucht nur Python: python tools/bewohner_toene.py
Eigene Aufnahmen gehen auch: einfach die WAV-Dateien ersetzen."""
import math
import random
import wave
from array import array
from pathlib import Path

RATE = 22050
ZIEL = Path(__file__).resolve().parent.parent / "sounds" / "bewohner"


def verlauf(punkte, u):
    x = min(max(u, 0.0), 1.0) * (len(punkte) - 1)
    i = min(int(x), len(punkte) - 2)
    t = x - i
    return punkte[i] * (1 - t) + punkte[i + 1] * t


def bandpass(sig, hz, guete):
    """hz darf eine Liste sein: wandert über die Dauer (Mundform)"""
    y, b1, b2, n = [], 0.0, 0.0, len(sig)
    for i, x in enumerate(sig):
        f = verlauf(hz, i / n) if isinstance(hz, list) else hz
        g = 2 * math.sin(math.pi * min(f, RATE / 6.5) / RATE)
        b1 += g * (x - b1 / guete - b2)
        b2 += g * b1
        y.append(b1)
    return y


def saege(dauer, hoehe, zittern=0.0, tempo=6.0):
    phase, s = 0.0, []
    n = int(dauer * RATE)
    for i in range(n):
        t = i / RATE
        phase += verlauf(hoehe, i / n) * (1 + zittern * math.sin(2 * math.pi * tempo * t)) / RATE
        s.append(2 * (phase % 1.0) - 1)
    return s


def rauschen(dauer):
    return [random.uniform(-1, 1) for _ in range(int(dauer * RATE))]


def huelle(s, punkte):
    return [x * verlauf(punkte, i / len(s)) for i, x in enumerate(s)]


def summe(*teile):
    n = max(len(t) for t in teile)
    return [sum(t[i] for t in teile if i < len(t)) for i in range(n)]


def mal(s, k):
    return [x * k for x in s]


def spaeter(s, zeit):
    return [0.0] * int(zeit * RATE) + s


def summen():
    """Mmmh mit geschlossenem Mund (ein C, das Spiel stimmt es um)"""
    d = 0.30
    s = [math.sin(2 * math.pi * 261.6 * i / RATE) + 0.35 * math.sin(4 * math.pi * 261.6 * i / RATE) + 0.12 * math.sin(6 * math.pi * 261.6 * i / RATE)
         for i in range(int(d * RATE))]
    return huelle(s, [0, 1, 0.9, 0.8, 0.65, 0.3, 0])


def maeh():
    """M mit geschlossenem Mund, dann ein meckerndes Äh"""
    q = saege(0.62, [300, 330, 325, 310, 270], 0.055, 13.0)
    s = summe(bandpass(q, [320, 700, 780, 760, 620], 5), mal(bandpass(q, [900, 1650, 1750, 1700, 1400], 7), 0.7), mal(bandpass(q, 2600, 8), 0.25))
    s = [x * (0.72 + 0.28 * math.sin(2 * math.pi * 13.0 * i / RATE)) for i, x in enumerate(s)]
    return huelle(s, [0, 0.5, 0.9, 1, 1, 0.9, 0.7, 0.35, 0])


def schnarchen():
    ein = huelle([x * (0.55 + 0.45 * math.sin(2 * math.pi * 27 * i / RATE)) for i, x in enumerate(bandpass(rauschen(0.75), [380, 620, 520], 3))], [0, 0.5, 1, 0.8, 0])
    aus = huelle(bandpass(rauschen(0.8), [1500, 900, 700], 4), [0, 0.35, 0.3, 0.15, 0])
    return summe(ein, spaeter(aus, 0.85))


def hatschi():
    """Haa (Luft holen) steckt in der Bewegung davor, hier kommt nur das TSCHI!"""
    zisch = huelle(bandpass(rauschen(0.38), [2600, 2300, 1500], 2), [1, 0.9, 0.5, 0.2, 0.05, 0])
    q = saege(0.42, [340, 430, 380, 250], 0.02, 9)
    ruf = huelle(summe(bandpass(q, [420, 330, 320], 5), mal(bandpass(q, [1500, 2100, 1900], 7), 0.6)), [0, 1, 0.8, 0.4, 0])
    return summe(mal(zisch, 0.9), spaeter(mal(ruf, 1.0), 0.05))


def helm():
    """Klonk! Verstimmte Teiltöne wie bei einem Topf"""
    s = []
    for i in range(int(0.5 * RATE)):
        t = i / RATE
        s.append(sum(a * math.sin(2 * math.pi * f * t) * math.exp(-t * d) for f, a, d in
                     [(640, 1.0, 11), (1015, 0.7, 14), (1730, 0.5, 19), (2390, 0.35, 26), (3270, 0.2, 40)]))
    klack = huelle(rauschen(0.012), [1, 0.3, 0])
    return huelle(summe(s, mal(klack, 1.4)), [1, 0.8, 0.5, 0.2, 0])


def schreibe(name, s, laut):
    spitze = max(abs(x) for x in s) or 1.0
    daten = array("h", (int(32000 * laut * x / spitze) for x in s))
    with wave.open(str(ZIEL / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(daten.tobytes())
    print(name, round(len(s) / RATE, 2), "s")


if __name__ == "__main__":
    random.seed(4)
    ZIEL.mkdir(parents=True, exist_ok=True)
    for f, laut in ((summen, 0.55), (maeh, 0.8), (schnarchen, 0.6), (hatschi, 0.85), (helm, 0.6)):
        schreibe(f.__name__, f(), laut)
