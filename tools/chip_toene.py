# Rechnet die Piepser für den Retro-Automaten im Drachenhort (sounds/geheim/chip_*.wav und das Lied chip.wav).
# Alles selbst erzeugt: Rechteck- und Dreieckwellen, 8 Bit, 11025 Hz. Aufruf im Projektordner: python tools/chip_toene.py
import math, os, random, struct, wave

R = 11025
random.seed(8)


def schreibe(name, w):
    os.makedirs("sounds/geheim", exist_ok=True)
    with wave.open("sounds/geheim/%s.wav" % name, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(1)
        f.setframerate(R)
        f.writeframes(bytes(max(0, min(255, int(128 + 100 * max(-1.0, min(1.0, x))))) for x in w))


def ton(von, bis, zeit, laut=0.6, puls=0.5, art="rechteck", ab=1.0):
    n, ph, aus = int(R * zeit), 0.0, []
    for i in range(n):
        k = i / n
        ph += (von * (bis / von) ** k) / R
        p = ph % 1.0
        if art == "rechteck":
            x = 1.0 if p < puls else -1.0
        elif art == "dreieck":
            x = 4 * abs(p - 0.5) - 1
        else:
            x = random.choice([-1, 1]) if i % max(1, int(R / von)) == 0 else aus[-1] / max(0.001, laut * (1 - ab * (i - 1) / n)) if aus else 1
        aus.append(max(-1, min(1, x)) * laut * (1 - ab * k))
    return aus


def rausch(zeit, laut=0.6, schritt=3):
    n, x, aus = int(R * zeit), 0, []
    for i in range(n):
        if i % schritt == 0:
            x = random.uniform(-1, 1)
        aus.append(x * laut * (1 - i / n) ** 1.5)
    return aus


schreibe("chip_jump", ton(210, 700, 0.17, 0.5, 0.25))
schreibe("chip_coin", ton(988, 988, 0.07, 0.5, ab=0.1) + ton(1319, 1319, 0.26, 0.5))
schreibe("chip_bump", ton(160, 70, 0.10, 0.7))
schreibe("chip_stomp", ton(500, 90, 0.16, 0.6, 0.25))
schreibe("chip_break", rausch(0.28, 0.8, 4))
schreibe("chip_spring", ton(180, 900, 0.30, 0.5, 0.125))
schreibe("chip_star", sum([ton(f, f, 0.07, 0.5, 0.25, ab=0.3) for f in (523, 659, 784, 1047, 1319, 1568)], []))
schreibe("chip_pups", sum([ton(f, f * 0.8, 0.045, 0.75, 0.5, ab=0.2) for f in (95, 80, 100, 72, 88, 60, 55)], []))

# Lied: zwei Stimmen und Schlagzeug, 8 Takte, eigene Melodie
N = {"-": 0}
for o in range(2, 7):
    for i, t in enumerate(["c", "cis", "d", "dis", "e", "f", "fis", "g", "gis", "a", "ais", "h"]):
        N[t + str(o)] = 440.0 * 2 ** ((o - 4) + (i - 9) / 12)
ACHTEL = 0.17
oben = ("c5 e5 g5 e5 a5 - g5 - f5 a5 c6 a5 g5 - e5 - d5 f5 a5 f5 g5 - f5 - e5 d5 c5 d5 g4 - - - "
        "c5 e5 g5 e5 a5 - c6 - h5 g5 a5 h5 c6 - g5 - f5 e5 d5 f5 e5 d5 c5 e5 d5 h4 g4 h4 c5 - c5 -").split()
unten = "c3 g3 c3 g3 f3 c3 f3 c3 d3 a3 g3 d3 c3 g3 g2 g3 c3 g3 a2 e3 g3 d3 c3 g3 f3 c3 g3 d3 g2 g3 c3 c3".split()
lied = [0.0] * int(R * ACHTEL * len(oben))


def misch(ab, w):
    for i, x in enumerate(w):
        if ab + i < len(lied):
            lied[ab + i] += x


for i, n in enumerate(oben):
    if n != "-":
        misch(int(R * ACHTEL * i), ton(N[n], N[n], ACHTEL * (1.7 if i + 1 < len(oben) and oben[i + 1] == "-" else 0.92), 0.30, 0.25, ab=0.65))
    if i % 2 == 0:
        misch(int(R * ACHTEL * i), ton(N[unten[i // 2]], N[unten[i // 2]], ACHTEL * 1.8, 0.42, art="dreieck", ab=0.4))
    misch(int(R * ACHTEL * i), rausch(0.05 if i % 4 != 2 else 0.10, 0.10 if i % 4 != 2 else 0.24, 1 if i % 4 != 2 else 3))
schreibe("chip", lied)
