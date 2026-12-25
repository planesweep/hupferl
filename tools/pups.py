"""Rechnet die Pups-Geräusche nach sounds/pups1.wav bis pups6.wav. Braucht nur Python: python tools/pups.py
Ein Pups ist ein flatternder Verschluss: ein Brummen aus vielen kleinen Luftstößen, deren Tonhöhe und Stärke ständig wackeln.
Eigene Aufnahmen gehen auch: einfach die WAV-Dateien ersetzen (oder mit papa_stimme.py schneiden)."""
import math
import random
import wave
from array import array
from pathlib import Path

RATE = 44100
ZIEL = Path(__file__).resolve().parent.parent / "sounds"

# Name: Dauer (s), Tonhöhe über die Zeit (Hz), Flattern (Hz), Rauheit 0..1, Luft 0..1, Aussetzer 0..1, Helligkeit (Hz)
SORTEN = {
    "pups1": (0.42, [96, 88, 74, 60], 11, 0.35, 0.18, 0.10, 1100),          # der Klassiker
    "pups2": (0.85, [70, 78, 66, 82, 58, 50], 8, 0.50, 0.22, 0.22, 900),    # lang und knatternd
    "pups3": (0.30, [150, 190, 240, 330], 16, 0.20, 0.12, 0.04, 2100),      # quietscht hoch
    "pups4": (0.20, [120, 92], 13, 0.25, 0.25, 0.0, 1300),                  # kurz: pf!
    "pups5": (1.15, [62, 74, 70, 96, 84, 130, 210], 7, 0.45, 0.18, 0.26, 1300),  # große Oper mit Fragezeichen
    "pups6": (0.62, [84, 60, 92, 56, 100, 52], 6, 0.55, 0.30, 0.34, 800),   # blubbert
}


def verlauf(punkte, u):
    x = u * (len(punkte) - 1)
    i = min(int(x), len(punkte) - 2)
    t = x - i
    t = t * t * (3 - 2 * t)
    return punkte[i] * (1 - t) + punkte[i + 1] * t


class Resonanz:
    """Hallraum im Po: schmaler Bandpass"""

    def __init__(self, hz, breite):
        r = math.exp(-math.pi * breite / RATE)
        self.a1, self.a2 = 2 * r * math.cos(2 * math.pi * hz / RATE), -r * r
        self.g = (1 - r) * 1.6
        self.y1 = self.y2 = 0.0

    def __call__(self, x):
        y = self.g * x + self.a1 * self.y1 + self.a2 * self.y2
        self.y2, self.y1 = self.y1, y
        return y


def pups(dauer, hoehe, flattern, rau, luft, aussetzer, hell, zufall):
    n = int(dauer * RATE)
    phase, stoss, tief = 0.0, 1.0, 0.0
    wackel = ziel = 0.0
    raeume = [(Resonanz(210, 260), 0.9), (Resonanz(480, 300), 0.9), (Resonanz(1150, 480), 0.6)]
    glatt = 1 - math.exp(-2 * math.pi * hell / RATE)
    y1 = y2 = 0.0
    roh, huellen = [], []
    for i in range(n):
        u = i / n
        t = i / RATE
        wackel += (ziel - wackel) * 0.004
        f = verlauf(hoehe, u) * (1 + rau * 0.55 * wackel + 0.10 * math.sin(2 * math.pi * flattern * t))
        phase += f / RATE
        if phase >= 1.0:
            # nächster Luftstoß: jeder ist etwas anders, manche fallen aus
            phase -= 1.0
            ziel = zufall.uniform(-1, 1)
            stoss = zufall.uniform(1 - 0.75 * rau, 1.0)
            if zufall.random() < aussetzer and 0.12 < u < 0.92:
                stoss *= 0.12
        # Klappe auf (steil), Luft raus (weich)
        puls = (math.exp(-phase * 5.0) - 0.20) * (1 - math.exp(-phase * 90)) + 0.35 * math.sin(2 * math.pi * phase * 2) * math.exp(-phase * 3)
        rausch = zufall.uniform(-1, 1) * luft * (0.35 + math.exp(-phase * 4))
        x = (puls + rausch) * stoss
        klang = 0.50 * x + sum(r(x) * g for r, g in raeume)
        y1 += (klang - y1) * glatt
        y2 += (y1 - y2) * glatt
        huelle = min(1.0, t / 0.006) * min(1.0, (dauer - t) / 0.05) * (0.80 + 0.20 * math.sin(2 * math.pi * flattern * 0.5 * t))
        tief += (y2 - tief) * 0.004          # Gleichanteil weg
        roh.append(y2 - tief)
        huellen.append(huelle)
    # leicht übersteuern: das macht den Klang fleischig, aber die Luftstöße bleiben hörbar
    laut = math.sqrt(sum(v * v for v in roh) / n)
    aus = [math.tanh(v / laut * 0.62) * h for v, h in zip(roh, huellen)]
    spitze = max(abs(v) for v in aus)
    return [v / spitze * 0.86 for v in aus]


def main():
    for k, (name, werte) in enumerate(SORTEN.items()):
        daten = pups(*werte, random.Random(70 + k))
        with wave.open(str(ZIEL / f"{name}.wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(array("h", (int(v * 32767) for v in daten)).tobytes())
        print(f"{name}.wav  {len(daten) / RATE:.2f} s")


if __name__ == "__main__":
    main()
