"""Rechnet die Musik für die sieben Endgegner nach sounds/music_boss<nr>_<lage>.ogg und alles, was dazugehört.

    python tools/musik.py              # alles neu rechnen (ein paar Minuten)
    python tools/musik.py 3 7          # nur Sturmvogel und Papa-Kopf
    python tools/musik.py klang        # nur Fanfaren, Herzklopfen, Gebrüll und Trommelschlag
    python tools/musik.py klangland    # nur die Musik der geheimen Welt und der Ton der Klangsteine
    python tools/musik.py 1 --grob     # schnell und nur zum Probieren: ohne Hall
    python tools/musik_pruefen.py      # danach: Lautheit, Schleifen, Klangfarbe, Harmonie nachmessen

Braucht numpy und ffmpeg (für OGG). Alles ist eigene Musik, hier als Noten aufgeschrieben:

  Akkorde    "Gm | D7/F# | Cm,A7"       ein Feld je Takt, mit Komma teilen sich zwei Akkorde den Takt
  Melodien   "G4:1.5 A4:.5 r:1 D5:1!"   Ton:Schläge, r = Pause, ! = betont, * = kurz
  Bass       "1-..5-.."                 1 = Basston des Akkords, 5 = Quinte, 8 = Oktave, - = weiter halten, . = Pause
  Begleitung "0121 2101"                Akkordtöne von unten nach oben durchgezählt
  Trommeln   "X..x..o."                 X laut, x mittel, o leise, , ganz leise. Die Zeichen teilen sich den Takt.

Jedes Stück besteht aus drei Lagen, die im Spiel genau gleichzeitig laufen (AudioStreamSynchronized):
  1 = das ganze Stück    2 = kommt unter zwei Dritteln der Kraft dazu    3 = unter einem Drittel
Am Anfang der Datei steht ein kurzer Auftakt, danach springt die Schleife immer auf "loop_offset" zurück.
Damit man die Naht nicht hört, läuft die Datei nach dem letzten Takt noch ein paar Sekunden in den Anfang hinein:
dort klingt der Hall vom Schluss schon mit. Die Werte für den Import trägt das Programm selbst in die .import-Dateien ein.
Die Instrumente stehen in musik_klang.py."""
import re
import subprocess
import sys
import wave
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np

import musik_klang as K
from musik_klang import F4, RATE

ZIEL = Path(__file__).resolve().parent.parent / "sounds"
LAGEN = (1, 2, 3)
# Lautheit (LUFS) von Lage 1, 1+2 und 1+2+3. Die Level-Musik liegt bei etwa -14.
ZIEL_LAUT = (-14.0, -12.0, -10.2)
DECKE = 0.89          # höchste Spitze der ganzen Summe

NAMEN = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
ARTEN = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "dim": (0, 3, 6), "dim7": (0, 3, 6, 9),
         "m7b5": (0, 3, 6, 10), "aug": (0, 4, 8), "7b9": (0, 4, 7, 10, 1), "sus4": (0, 5, 7), "add9": (0, 4, 7, 2)}
STUFE = {"X": 1.0, "x": 0.74, "o": 0.52, ",": 0.34}


def halbton(name):
    return (NAMEN[name[0]] + {"#": 1, "b": -1, "": 0}[name[1:]]) % 12


def ton(text):
    """"Eb4" -> 63"""
    m = re.fullmatch(r"([A-G][#b]?)(\d)", text)
    n = m[1]
    return NAMEN[n[0]] + {"#": 1, "b": -1, "": 0}[n[1:]] + 12 * (int(m[2]) + 1)


class Akkord:
    def __init__(self, text):
        m = re.fullmatch(r"([A-G][#b]?)(m7b5|maj7|dim7|dim|aug|m7|m|7b9|7|sus4|add9)?(?:/([A-G][#b]?))?", text)
        if not m:
            raise ValueError("Akkord? " + text)
        self.name = text
        self.grund = halbton(m[1])
        self.toene = [(self.grund + i) % 12 for i in ARTEN[m[2] or ""]]
        self.bass = halbton(m[3]) if m[3] else self.grund
        self.quinte = self.toene[2] if not m[3] else self.grund

    def leiter(self, ab, anzahl):
        """Akkordtöne ab einer Höhe aufwärts"""
        aus = [t for t in range(ab, ab + 12 * (anzahl // len(self.toene) + 2)) if t % 12 in self.toene]
        return aus[:anzahl]


def T(von, bis):
    return range(von, bis + 1)


class Spur:
    """Eine Stimme im Orchester. Alle Funktionen hängen Noten an: (Schlag, Dauer, Ton, Stärke, Klang-Zusätze)"""

    def __init__(self, stueck, name, instrument, lage, pegel, hall, melodie, locker, klang):
        self.stueck, self.name, self.instrument, self.lage = stueck, name, instrument, lage
        self.pegel, self.hall, self.melodie, self.locker, self.klang = pegel, hall, melodie, locker, klang
        self.noten = []

    def note(self, schlag, dauer, tonhoehe, staerke=0.8, **mehr):
        self.noten.append((schlag, dauer, ton(tonhoehe) if isinstance(tonhoehe, str) else tonhoehe, staerke, mehr))
        return self

    def spiele(self, takt, text, staerke=0.8, versatz=0, legato=0.96, **mehr):
        """Melodie ab diesem Takt. | wird geprüft: jeder Takt muss aufgehen."""
        t = takt
        for stueck in text.split("|"):
            b = self.stueck.start(t)
            for w in stueck.split():
                m = re.fullmatch(r"([^:]+):([\d.]+)([!*]*)", w)
                d = float(m[2])
                if m[1] != "r":
                    for n in m[1].split("+"):
                        self.note(b, d * (0.45 if "*" in m[3] else legato), ton(n) + versatz, min(1.0, staerke * (1.18 if "!" in m[3] else 1.0)), **mehr)
                b += d
            if abs(b - self.stueck.start(t + 1)) > 1e-6:
                raise ValueError(f"{self.stueck.name}, {self.name}, Takt {t}: {b - self.stueck.start(t)} Schläge statt {self.stueck.laenge(t)}: {stueck}")
            t += 1
        return self

    def doppel(self, andere, versatz=0, takte=None, staerke=1.0, kurz=1.0):
        """Spielt eine andere Stimme mit, zum Beispiel eine Oktave höher"""
        for b, d, n, v, m in list(andere.noten):
            if takte is None or (b >= 0 and self.stueck.takt_bei(b) in takte):
                self.noten.append((b, d * kurz, n + versatz, min(1.0, v * staerke), m))
        return self

    def zweite(self, andere, takte=None, abstand=3, staerke=0.9):
        """Zweite Stimme: der nächste Akkordton mindestens "abstand" Halbtöne unter der Melodie"""
        for b, d, n, v, m in list(andere.noten):
            if b < 0 or (takte is not None and self.stueck.takt_bei(b) not in takte):
                continue
            pcs = self.stueck.akkord(b).toene
            u = n - abstand
            while u % 12 not in pcs:
                u -= 1
            self.noten.append((b, d, u, v * staerke, m))
        return self

    def akkorde(self, takte, rhythmus, um=60, stimmen=4, staerke=0.7, legato=1.0):
        """Akkorde mit guter Stimmführung. rhythmus: Muster wie bei Trommeln, - hält weiter ("X---", "..x...x.")"""
        vorher = None
        for t in takte:
            b0, l = self.stueck.start(t), self.stueck.laenge(t) / len(rhythmus)
            i = 0
            while i < len(rhythmus):
                if rhythmus[i] in ".-":
                    i += 1
                    continue
                j = i + 1
                while j < len(rhythmus) and rhythmus[j] == "-":
                    j += 1
                # wechselt der Akkord mitten im gehaltenen Ton, wird neu angesetzt
                teile = [b0 + i * l] + [g for g in self.stueck.wechsel(t) if b0 + i * l + 1e-6 < g < b0 + j * l - 1e-6] + [b0 + j * l]
                for von, bis in zip(teile, teile[1:]):
                    lage = self.stueck.lage(self.stueck.akkord(von), um, stimmen, vorher)
                    vorher = lage
                    for n in lage:
                        self.note(von, (bis - von) * legato, n, staerke * STUFE[rhythmus[i]])
                i = j
        return self

    def begleitung(self, takte, muster, ab=48, staerke=0.7, laenge=0.85):
        """Zerlegte Akkorde: Ziffern zählen die Akkordtöne ab "ab" aufwärts"""
        muster = muster.replace(" ", "")
        for t in takte:
            l = self.stueck.laenge(t) / len(muster)
            for i, z in enumerate(muster):
                if z == ".":
                    continue
                b = self.stueck.start(t) + i * l
                n = self.stueck.akkord(b).leiter(ab, 10)[int(z)]
                schwer = 1.0 if abs(b - round(b)) < 1e-6 and i % max(1, len(muster) // 4) == 0 else 0.80 + 0.06 * (i % 2 == 0)
                self.note(b, l * laenge, n, staerke * schwer)
        return self

    def bass(self, takte, muster, ab=28, staerke=0.85, laenge=0.92, fuellung=None):
        for t in takte:
            mu = (fuellung or {}).get(t, muster)
            l = self.stueck.laenge(t) / len(mu)
            for i, z in enumerate(mu):
                if z in ".-":
                    continue
                j = i + 1
                while j < len(mu) and mu[j] == "-":
                    j += 1
                b = self.stueck.start(t) + i * l
                a = self.stueck.akkord(b)
                pc = {"1": a.bass, "8": a.bass, "3": a.toene[1], "5": a.quinte}[z]
                n = ab + (pc - ab) % 12 + (12 if z == "8" else 0)
                self.note(b, (j - i) * l * laenge, n, staerke * (1.0 if i == 0 else 0.88))
        return self

    def schlag(self, takte, muster, staerke=0.9, fuellung=None):
        for t in takte:
            mu = (fuellung or {}).get(t, muster)
            mu = mu.replace(" ", "")
            l = self.stueck.laenge(t) / len(mu)
            for i, z in enumerate(mu):
                if z in STUFE:
                    self.note(self.stueck.start(t) + i * l, l, self.stueck.grund, staerke * STUFE[z])
        return self

    def wirbel(self, von, bis, leise, laut, je_schlag=8, tonhoehe=None):
        """Trommelwirbel, der anschwillt. von und bis in Schlägen."""
        n = round((bis - von) * je_schlag)
        for i in range(n):
            u = i / max(1, n - 1)
            self.note(von + i / je_schlag, 1 / je_schlag, tonhoehe or self.stueck.grund, (leise + (laut - leise) * u ** 1.5) * (1.0 if i % 2 == 0 else 0.88))
        return self

    def wirbel_bass(self, takte, leise, laut, je_schlag=6, ab=38):
        """Paukenwirbel über mehrere Takte, der mit dem Bass wandert"""
        takte = list(takte)
        for i, t in enumerate(takte):
            u, o = (leise + (laut - leise) * x / len(takte) for x in (i, i + 1))
            b = self.stueck.start(t)
            self.wirbel(b, b + self.stueck.laenge(t), u, o, je_schlag, ab + (self.stueck.akkord(b).bass - ab) % 12)
        return self

    def laeufe(self, takte, leiter, ab, formen, staerke=0.7, laenge=0.9):
        """Schnelle Tonleiter-Läufe. leiter = Tonnamen, formen = Listen mit Stufen über dem Akkordton, der ab "ab" am nächsten liegt"""
        basis = {halbton(x) for x in leiter.split()}
        for k, t in enumerate(takte):
            form = formen[k % len(formen)]
            l = self.stueck.laenge(t) / len(form)
            for i, stufe in enumerate(form):
                if stufe is None:
                    continue
                b = self.stueck.start(t) + i * l
                a = self.stueck.akkord(b)
                pcs = set(a.toene) | {p for p in basis if not any((p - q) % 12 in (1, 11) and p not in a.toene for q in a.toene)}
                reihe = [n for n in range(ab - 24, ab + 52) if n % 12 in pcs]
                fuss = min((n for n in reihe if n % 12 in a.toene), key=lambda n: abs(n - ab))
                self.note(b, l * laenge, reihe[reihe.index(fuss) + stufe], staerke * (1.0 if i % 4 == 0 else 0.82))
        return self

    def oberstimme(self, takte, rhythmus, um, staerke=0.7, legato=1.0, melodie=None):
        """Ruhige Gegenstimme aus Akkordtönen, die sich möglichst wenig bewegt, aber nicht auf der Stelle steht"""
        letzter, richtung = um, 1
        for t in takte:
            b = self.stueck.start(t)
            for d in rhythmus:
                pcs = self.stueck.akkord(b).toene
                wahl = [n for n in range(um - 9, um + 10) if n % 12 in pcs]
                n = min(wahl, key=lambda n: abs(n - letzter - 2 * richtung) + (1.5 if n == letzter else 0))
                if n == letzter or abs(n - um) > 6:
                    richtung = -1 if n >= um else 1
                self.note(b, d * legato, n, staerke)
                letzter = n
                b += d
        return self


class Stueck:
    def __init__(self, nr, name, tempo, akkorde, schlaege=4, vorlauf=5, grund="G1", hall=2.6, laengen=None):
        self.nr, self.name, self.tempo, self.vorlauf, self.grund, self.hall = nr, name, tempo, vorlauf, ton(grund), hall
        felder = [f.strip() for f in akkorde.split("|")]
        self._laenge = [(laengen or {}).get(i + 1, schlaege) for i in range(len(felder))]
        self._start = list(np.cumsum([0] + self._laenge))
        self._akkorde = []
        for i, f in enumerate(felder):
            teile = [Akkord(x.strip()) for x in f.split(",")]
            for j, a in enumerate(teile):
                self._akkorde.append((self._start[i] + self._laenge[i] * j / len(teile), a))
        self.spuren, self.bogen = [], [(1, 1.0)]

    @property
    def takte(self):
        return len(self._laenge)

    @property
    def schlaege(self):
        return float(self._start[-1])

    def start(self, takt):
        return float(self._start[takt - 1])

    def laenge(self, takt):
        return self._laenge[takt - 1]

    def takt_bei(self, schlag):
        return int(np.searchsorted(self._start, schlag + 1e-6, side="right"))

    def akkord(self, schlag):
        aus = self._akkorde[0][1]
        for b, a in self._akkorde:
            if b <= schlag + 1e-6:
                aus = a
        return aus

    def wechsel(self, takt):
        return [b for b, _ in self._akkorde if self.start(takt) <= b < self.start(takt + 1)]

    def lage(self, akkord, um, stimmen, vorher):
        return list(_lage(tuple(akkord.toene), um, stimmen, tuple(vorher) if vorher and len(vorher) == stimmen else None))

    def dynamik(self, *punkte):
        """(Takt, Stärke) ... dazwischen wird es allmählich lauter oder leiser"""
        self.bogen = sorted(punkte)

    def staerke(self, schlag):
        if schlag < 0:
            return 1.0
        t = self.takt_bei(schlag)
        return float(np.interp(t + (schlag - self.start(t)) / self.laenge(t), *zip(*self.bogen)))

    def spur(self, name, instrument, lage, pegel, hall=0.30, melodie=False, locker=0.006, **klang):
        s = Spur(self, name, instrument, lage, pegel, hall, melodie, locker, klang)
        self.spuren.append(s)
        return s


@lru_cache(maxsize=None)
def _lage(pcs, um, stimmen, vorher):
    """Akkordlage suchen: alle Töne dabei, nah an der Mitte, kleine Schritte von der vorigen Lage"""
    wahl = [n for n in range(um - 11, um + 12) if n % 12 in pcs]
    bestes, wert = None, 1e9

    def weiter(teil, ab):
        nonlocal bestes, wert
        if len(teil) == stimmen:
            fehlt = len(set(pcs[:stimmen]) - {n % 12 for n in teil})
            w = 30 * fehlt + abs(sum(teil) / stimmen - um) * 1.2
            w += sum(2 for a, b in zip(teil, teil[1:]) if b - a < 3)
            if vorher:
                w += sum(abs(a - b) for a, b in zip(teil, vorher))
            if w < wert:
                bestes, wert = tuple(teil), w
            return
        for i in range(ab, len(wahl)):
            if not teil or wahl[i] - teil[-1] <= 12:
                weiter(teil + [wahl[i]], i + 1)
    weiter([], 0)
    return bestes


# ================================================================ Die Stücke

def auftakt(s, akkord, klein=0, wirbel=2.5, melodie=None):
    """Das große RUMMS zu Beginn: Tutti-Schlag, Stille (da brüllt der Gegner), Wirbel in den ersten Takt hinein"""
    v = -s.vorlauf
    a = Akkord(akkord)
    tiefe = 36 + (a.bass - 36) % 12
    s.spur("Auftakt Blech", "posaune", 1, -17, 0.5, knurren=0.9)
    b = s.spuren[-1]
    for n in [tiefe, tiefe + 12] + a.leiter(tiefe + 13, 3):
        b.note(v, 1.6, n, 0.95)
    h = s.spur("Auftakt Pauken", "pauke", 1, -17, 0.4)
    h.note(v, 1, tiefe, 1.0).note(v + 0.25, 1, tiefe, 0.8)
    h.wirbel(-wirbel, 0, 0.30, 0.95, 6 if s.tempo > 130 else 8, tiefe)
    g = s.spur("Auftakt Trommel", "taiko", 1, -16, 0.4)
    g.note(v, 1, s.grund, 1.0)
    for i, x in enumerate([-1.0, -0.5]):
        g.note(x, 1, s.grund, 0.75 + 0.2 * i)
    s.spur("Auftakt Gong", "tamtam", 1, -22, 0.4).note(v, 1, s.grund, 1.0)
    s.spur("Auftakt Becken", "becken", 1, -23, 0.3).note(v, 1, s.grund, 1.0)
    s.spur("Auftakt Schwellen", "schwellen", 1, -23, 0.3).note(-wirbel, wirbel, s.grund, 0.9)


def einsaetze(s, takte, schwellen=2.0, lage=1, laut=0.9):
    """Beckenschlag auf die Eins neuer Abschnitte, davor ein anschwellendes Becken"""
    b = s.spur(f"Becken {lage}", "becken", lage, -25, 0.3)
    r = s.spur(f"Schwellen {lage}", "schwellen", lage, -26, 0.3)
    for t in takte:
        b.note(s.start(t), 1, s.grund, laut)
        ende = s.start(t) if t > 1 else s.schlaege
        if schwellen:
            r.note(ende - schwellen, schwellen, s.grund, 0.85)


def koenig_grumpel():
    """Majestätischer Marsch, der über die eigenen Füße stolpert: Takt 24 hat einen Schlag zu viel."""
    s = Stueck(1, "König Grumpel", 112, """
        Gm | D7/F# | Gm | Eb | Cm | Gm/D | A7/C# | D7 |
        Bb | F7/A | Bb | Gb | Ebm | Bb/F | Gb7 | D7 |
        Gm | C#dim7/G | Gm | F#dim7/G | Eb | Cm | C#dim7 | D7""", vorlauf=5, grund="G1", hall=2.1, laengen={24: 5})
    s.dynamik((1, 0.88), (8, 0.98), (9, 0.74), (12, 0.80), (16.9, 0.98), (17, 0.82), (24.5, 1.0))
    A, B, C = T(1, 8), T(9, 16), T(17, 24)
    auftakt(s, "Gm")
    s.spur("Auftakt Tuba", "tuba", 1, -18).note(-2, 0.4, "D2", 0.8).note(-1.5, 0.4, "D2", 0.8).note(-1, 0.9, "F#2", 0.95, biegung=[-3, 0, 0])

    mel = s.spur("Melodie", "posaune", 1, -17.5, 0.30, melodie=True)
    mel.spiele(1, """G3:.75! G3:.25 G3:1 Bb3:.75 A3:.25 G3:1 | F#3:.75! F#3:.25 F#3:1 A3:.75 G3:.25 F#3:1 |
        G3:.75! A3:.25 Bb3:1 D4:.75 C4:.25 Bb3:1 | Eb4:2! D4:.5 C4:.5 Bb3:1 |
        C4:.75! D4:.25 Eb4:1 G3:1* C4:1* | Bb3:.75! C4:.25 D4:1 G3:1* Bb3:1* |
        C#4:.75! A3:.25 E3:1 G3:.75 E3:.25 C#3:1 | D3:1! r:.5 D3:.25 D3:.25 F#3:1 A3:1!""", 0.88)
    mel.spiele(17, """G3:1! r:.5 G3:.5* Bb3:.5* r:.5 D4:1! | C#4:1! r:.5 C#4:.5* E4:.5* r:.5 Bb3:1! |
        D4:1! r:.5 D4:.5* G4:.5* r:.5 Bb4:1! | A4:1! r:.5 F#4:.5* Eb4:.5* r:.5 C4:1! |
        Bb4:1.5! G4:.5 Eb4:1 G4:1 | C5:1.5! G4:.5 Eb4:1 C4:1 |
        C#4:.5* E4:.5* G4:.5* Bb4:.5* C#4:.5* E4:.5* G4:.5* Bb4:.5* | D4:.5! F#4:.5 A4:.5 C5:.5 r:3""", 0.88)
    s.spur("Hörner", "horn", 1, -20, 0.40).doppel(mel, 0, T(1, 8)).doppel(mel, 0, T(21, 24))
    stolz = s.spur("Hörner Mitte", "horn", 1, -18, 0.42, melodie=True, stimmen=5)
    stolz.spiele(9, """F4:.5 r:.5 Bb4:1! D5:1 F5:1! | Eb5:1.5! D5:.5 C5:1 A4:1 | D5:1.5! C5:.5 Bb4:1 F4:1 | Gb4:1.5! Bb4:.5 Db5:2! |
        Eb5:1! Db5:.5 Bb4:.5 Gb4:1 Eb4:1 | F4:1.5! Bb4:.5 D5:2! | Gb5:1! E5:1 Db5:1 Bb4:1 | A4:.5* r:.5 C5:.5* r:.5 F#5:1! D5:1""", 0.85)
    # der Hofstaat: Fagott plappert nach, Xylofon klappert mit
    fag = s.spur("Fagott", "fagott", 1, -21.5, 0.25)
    fag.begleitung(A, "0.2.1.2.", 43, 0.75, 0.45).begleitung(B, "02120212", 43, 0.75, 0.45).doppel(mel, -12, C)
    s.spur("Xylofon", "xylofon", 1, -25, 0.25).doppel(stolz, 12, B, 0.8)
    # Hmpf-ta
    s.spur("Tuba", "tuba", 1, -18.5, 0.22, locker=0.004).bass(A, "1-..5-..", 29, 0.95).bass(B, "1-..5-..", 29, 0.85).bass(T(17, 22), "1-.11-5-", 29, 0.95)
    s.spuren[-1].bass([23], "1-1-1-1-", 29, 0.95)
    # Takt 24: Rumms ... Tuba rutscht aus ... Hoppla
    s.spuren[-1].note(s.start(24), 0.9, "D2", 1.0).note(s.start(24) + 2.5, 1.0, "D3", 0.9, biegung=[0, 0, -3, -8, -12, -12]).note(s.start(24) + 4, 0.4, "F#2", 0.8).note(s.start(24) + 4.5, 0.4, "A2", 0.9)
    s.spur("Bässe", "baesse", 1, -20.5, 0.22).bass(A, "1.1.5.1.", 36, 0.8, 0.6).bass(B, "1...5...", 36, 0.7, 0.5).bass(T(17, 23), "11.111.1", 36, 0.9, 0.6)
    s.spur("Nachschlag", "horn", 1, -23.5, 0.3, stimmen=3).akkorde(A, "..x...x.", 57, 3, 0.75, 0.55).akkorde(B, "..x...x.", 57, 3, 0.65, 0.5)
    s.spur("Zupfer", "pizzicato", 1, -23, 0.3).akkorde(A, "..x...x.", 64, 3, 0.8).akkorde(B, "..x...xx", 64, 3, 0.8)
    pk = s.spur("Pauken", "pauke", 1, -19, 0.35, locker=0.003)
    pk.bass(A, "1...5...", 38, 0.9, fuellung={4: "1...5.55", 8: "1.1.1115"}).bass(B, "1.......", 38, 0.75, fuellung={12: "1.....11", 16: "1.1.1.11"})
    pk.bass(T(17, 23), "1..11...", 38, 0.95, fuellung={20: "1..11.55", 23: "1.1.1111"})
    for i in range(4):
        pk.note(s.start(24) + 4 + i * 0.25, 0.25, "D2", 0.6 + 0.12 * i)
    pk.note(s.start(24), 1, "D2", 1.0)
    s.spur("Große Trommel", "grosse_trommel", 1, -20, 0.3, locker=0.003).schlag([*A, *B], "X...x...", 0.9).schlag(T(17, 23), "X..Xx...", 0.95).schlag([24], "X....", 1.0)
    s.spur("Kleine Trommel", "kleine_trommel", 1, -26, 0.25).schlag([*A, *B, *T(17, 23)], "x..,x.x,x..,x.xx", 0.7, {8: "x.xxx.xxxxxxxxxx", 16: "x..,x.x,xxxxxxxx", 23: "xxxxxxxxxxxxXxXx"})
    einsaetze(s, (1, 9, 17))

    # unter der halben Kraft
    tr = s.spur("Trompeten", "trompete", 2, -20, 0.35)
    tr.doppel(mel, 12, A, 0.95).zweite(mel, None, 3, 0.7).doppel(stolz, 0, B, 0.8).doppel(mel, 12, T(17, 20))
    s.spur("Zittern", "zittern", 2, -23, 0.4).akkorde(A, "X---X---", 67, 4, 0.75).akkorde(T(17, 23), "X-------", 67, 4, 0.8)
    s.spur("Geigen Mitte", "streicher", 2, -21.5, 0.4).begleitung(B, "0121212321212121", 67, 0.75, 0.8)
    s.spur("Chor", "chor_oh", 2, -23, 0.5).akkorde(T(5, 8), "X-------", 60, 4, 0.8).akkorde([*T(12, 16), *C], "X-------", 60, 4, 0.8)
    s.spur("Marschtrommel", "kleine_trommel", 2, -22.5, 0.28, mitte=-0.15).schlag(range(1, 24), "X.xxX.xxX.xxXxxx", 0.85, {8: "XxxxXxxxXXXXXXXX", 16: "XxxxXxxxXXXXXXXX"})
    s.spuren[-1].wirbel(s.start(24) + 1, s.start(24) + 5, 0.2, 0.9, 8)
    s.spur("Taiko", "taiko", 2, -19, 0.35, locker=0.004).schlag(range(1, 24), "X.....x.X.x...x.", 0.9, {8: "X...X...X.X.XXXX", 16: "X...X...X.X.XXXX", 23: "X.X.X.X.XXXXXXXX"}).schlag([24], "X.........", 1.0)
    einsaetze(s, (5, 13, 21), 1.0, 2, 0.75)

    # letztes Viertel: jetzt rennt der ganze Hofstaat
    s.spur("Rennende Trommeln", "trommel", 3, -20, 0.25).schlag(range(1, 24), "XoxoXoxoXoxoXxxx", 0.85).schlag([24], "X.......XXxXXxXXXXXX", 0.9)
    s.spur("Läufe", "streicher", 3, -20, 0.35).laeufe(range(1, 24), "G A Bb C D Eb F#", 79, [[0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5, 6, 7], [7, 6, 5, 4, 3, 4, 3, 2, 1, 2, 1, 0, -1, 0, 1, 2]], 0.8)
    s.spur("Stöße", "posaune", 3, -21, 0.35, knurren=0.8).akkorde([*A, *T(17, 23)], "x..x..x.", 55, 4, 0.9, 0.5).akkorde(B, "x..x..x.", 55, 4, 0.8, 0.5)
    s.spur("Jubel oben", "trompete", 3, -22, 0.4).oberstimme(range(1, 24), (2, 1, 1), 81, 0.8)
    s.spur("Glocken", "glocke", 3, -25, 0.5).bass(range(1, 24), "1-------", 55, 0.8)
    s.spur("Chor voll", "chor", 3, -22, 0.5).akkorde(range(1, 24), "X---X---", 66, 4, 0.85)
    s.spur("Becken schnell", "becken", 3, -26, 0.25).schlag(range(1, 24), "x...x...", 0.7)
    return s


def frost_grumpel():
    """Spieluhr im Eis über einem Puls, der nicht aufhört. E-Moll und C-Moll liegen eiskalt nebeneinander."""
    s = Stueck(2, "Frost-Grumpel", 126, """
        Em | Cm | Em | F#m7b5 | Am | Em/B | C7 | B7 |
        Em | Cm | Em | F#dim7 | Am | Em/B | C7 | B7 |
        Gm | Eb | Bbm | Gb | Cm | Ab | F#m7b5 | B7 |
        Em | F/E | Em | D#dim7/E | C | Am | F#dim7 | B7""", vorlauf=6, grund="E1", hall=3.0)
    s.dynamik((1, 0.72), (8, 0.82), (9, 0.86), (16.9, 0.96), (17, 0.90), (24.9, 1.05), (25, 0.62), (28.9, 0.72), (29, 0.80), (32.95, 1.05))
    A, A2, B, C, D = T(1, 8), T(9, 16), T(17, 24), T(25, 28), T(29, 32)
    auftakt(s, "Em", wirbel=2.5)
    v = s.spur("Auftakt Eis", "spieluhr", 1, -20, 0.6)
    for i, n in enumerate(["B6", "G6", "E6", "D#6", "C6", "B5", "G5", "F#5"]):
        v.note(-4.5 + i * 0.25, 0.25, n, 0.9 - i * 0.04)

    uhr = s.spur("Spieluhr", "spieluhr", 1, -18.5, 0.5, melodie=True, locker=0.004)
    uhr.spiele(1, """B5:1! G5:.5 E5:.5 G5:1 F#5:.5 E5:.5 | Eb5:1! G5:.5 C6:.5 Eb6:1 D6:.5 C6:.5 | B5:1! E6:.5 D#6:.5 E6:1 B5:.5 G5:.5 |
        A5:1! C6:.5 B5:.5 A5:1 F#5:.5 E5:.5 | C6:1! A5:.5 E5:.5 A5:1 B5:.5 C6:.5 | B5:1! G5:.5 E5:.5 G5:1 A5:.5 B5:.5 |
        Bb5:1! G5:.5 E5:.5 C6:1 Bb5:.5 G5:.5 | F#5:1! A5:.5 B5:.5 D#6:2""", 0.85)
    uhr.spiele(25, """E6:.5! B5:.5 G5:.5 B5:.5 E6:.5 B5:.5 G5:.5 B5:.5 | F6:.5! C6:.5 A5:.5 C6:.5 F6:.5 C6:.5 A5:.5 C6:.5 |
        G6:.5! E6:.5 B5:.5 E6:.5 G6:.5 E6:.5 B5:.5 E6:.5 | A6:.5! F#6:.5 C6:.5 F#6:.5 A6:.5 F#6:.5 D#6:.5 C6:.5""", 0.9)
    s.spur("Spieluhr Begleitung", "spieluhr", 1, -23, 0.5, locker=0.004).begleitung(A, "0.2.1.2.", 64, 0.6).begleitung([*A2, *D], "02413142", 71, 0.7).begleitung(B, "0241", 70, 0.6)
    s.spur("Eiszapfen", "glockenspiel", 1, -26, 0.6).doppel(uhr, 12, T(1, 8), 0.7).doppel(uhr, 0, C, 0.7)
    gei = s.spur("Geigen", "streicher", 1, -18, 0.45, melodie=True)
    gei.spiele(9, """E5:3! F#5:1 | G5:2! Eb5:2 | E5:1.5! F#5:.5 G5:1 B5:1 | A5:2! C6:2 | C6:1.5! B5:.5 A5:2 | B5:1.5! A5:.5 G5:2 |
        Bb5:2! G5:1 E5:1 | F#5:2! D#5:1 F#5:1 | D5:1.5! Bb4:.5 G4:1 D5:1 | Eb5:1.5! D5:.5 Bb4:1 G4:1 | F5:1.5! Db5:.5 Bb4:1 F5:1 |
        Gb5:1.5! F5:.5 Db5:1 Bb4:1 | G5:1.5! Eb5:.5 C5:1 G5:1 | Ab5:1.5! G5:.5 Eb5:1 C5:1 | A5:1.5! E5:.5 C6:1 A5:1 | B5:2! A5:1 F#5:1""", 0.85)
    gei.spiele(29, "E5:1! G5:1 C6:2 | A5:1! C6:1 E6:2 | A5:1! C6:1 D#6:2 | B5:1! D#6:1 F#6:1 A5:1", 0.9)
    s.spur("Hörner", "horn", 1, -20, 0.45).doppel(gei, -12, B).doppel(gei, -12, D)
    s.spur("Kalte Fläche", "zittern", 1, -25, 0.5).akkorde([*A, *A2], "X-------", 64, 4, 0.7).akkorde([*C, *D], "X-------", 67, 4, 0.75)
    s.spur("Celli lang", "streicher", 1, -24, 0.4, mitte=0.3, breite=0.5).akkorde(B, "X---X---", 55, 3, 0.8)
    # der Puls
    s.spur("Puls Bässe", "baesse", 1, -18.5, 0.18, locker=0.003).bass([*A, *A2, *B, *D], "11111111", 28, 0.85, 0.55).bass(C, "1.1.1.1.", 28, 0.7, 0.5)
    s.spur("Zupfbass", "zupfbass", 1, -20.5, 0.12, locker=0.003).bass([*A, *A2, *B, *D], "1..8..5.", 28, 0.85)
    s.spur("Herz", "grosse_trommel", 1, -19.5, 0.25, locker=0.002).schlag([*A, *A2, *B, *D], "X.X.X.X.", 0.85).schlag(C, "X.o.....", 0.9)
    s.spur("Taiko", "taiko", 1, -20.5, 0.4, locker=0.003).schlag([*A, *A2], "X.....x.", 0.8, {8: "X..x..XX", 16: "X.xxX.XX"}).schlag([*B, *D], "X..x..x.", 0.9, {24: "X.xxXxXX", 32: "XxXxXXXX"})
    s.spur("Rassel", "rassel", 1, -31, 0.2).schlag([*A, *A2, *B, *D], ",xo,,xo,,xo,,xox", 0.8)
    pk = s.spur("Pauken", "pauke", 1, -21, 0.4)
    pk.bass([*A2, *B], "1.......", 40, 0.8, fuellung={16: "1...1111", 24: "1.1.1111"}).wirbel_bass(T(31, 32), 0.25, 0.95)
    s.spur("Eiswind", "wind", 1, -29, 0.4)
    for t in (1, 5, 9, 13, 17, 21, 25, 27, 29):
        s.spuren[-1].note(s.start(t), 7.5 if t < 25 else 6, 0, 0.8)
    s.spur("Gong", "tamtam", 1, -27, 0.4).note(s.start(17), 4, 0, 0.8).note(s.start(25), 4, 0, 0.8)
    einsaetze(s, (1, 9, 17, 29), 3.0)

    s.spur("Geigen schnell", "streicher", 2, -20.5, 0.35).begleitung([*A, *A2, *B, *D], "0121 0121 0121 2321", 71, 0.75, 0.8).begleitung(C, "0.1.2.1.0.1.2.1.", 71, 0.6, 0.6)
    s.spur("Kleine Trommel", "kleine_trommel", 2, -23.5, 0.3).schlag([*A, *A2, *B, *D], "o.oxo.oxo.oxo.xx", 0.85, {8: "x.xxx.xxxxxxXXXX", 16: "x.xxx.xxxxxxXXXX", 24: "XxxxXxxxXXXXXXXX", 32: "XxxxXxxxXXXXXXXX"})
    s.spuren[-1].wirbel(s.start(27), s.start(29), 0.12, 0.85, 8)
    s.spur("Taiko stark", "taiko", 2, -18.5, 0.35, locker=0.004).schlag([*A, *A2, *B, *D], "X..x..X...x.X...", 0.95, {24: "X.x.X.x.X.X.XXXX", 32: "X.x.X.x.X.X.XXXX"}).schlag(C, "X...........x.x.", 0.8)
    s.spur("Chor", "chor_oh", 2, -22.5, 0.55).akkorde([*A, *A2, *B, *D], "X-------", 62, 4, 0.8).akkorde(C, "X-------", 64, 4, 0.7)
    s.spur("Hornrufe", "horn", 2, -20.5, 0.45).oberstimme(A, (3, 1), 62, 0.8).zweite(gei, None, 7, 0.9)
    s.spur("Posaunen", "posaune", 2, -22.5, 0.35).akkorde([*A2, *B, *D], "X--.X--.", 52, 3, 0.85, 0.8)

    s.spur("Rennende Trommeln", "trommel", 3, -19.5, 0.25).schlag([*A, *A2, *B, *D], "XooxXooxXooxXxxx", 0.88).schlag(C, "o.o.o.o.oooooxxx", 0.8)
    s.spur("Trompeten", "trompete", 3, -20.5, 0.4).doppel(gei, 0, [*A2, *B, *D], 0.95).doppel(uhr, -12, A, 0.8)
    s.spur("Chor voll", "chor", 3, -20.5, 0.55).oberstimme([*A, *A2, *B, *D], (2, 2), 76, 0.85).akkorde([*A, *A2, *B, *D], "X-------", 64, 3, 0.8)
    s.spur("Frostglocken", "glocke", 3, -24, 0.5).bass([*A, *A2, *B, *D], "1---5---", 52, 0.85)
    s.spur("Eissplitter", "xylofon", 3, -26, 0.4).begleitung([*A, *A2, *B, *D], "3231323132313234", 76, 0.8)
    s.spur("Geigen oben", "streicher", 3, -21, 0.45).doppel(gei, 12, [*A2, *B], 0.9).oberstimme(A, (1, 1, 2), 86, 0.8)
    s.spur("Becken schnell", "becken", 3, -26, 0.25).schlag([*A, *A2, *B, *D], "x...x...", 0.75)
    return s


def sturmvogel():
    """Sturm in c-Moll: die Geigen rennen ununterbrochen, darüber rufen Hörner und Trompeten."""
    s = Stueck(3, "Sturmvogel", 160, """
        Cm | Cm | Ab | G7 | Cm | Fm | Dm7b5 | G7 |
        Cm | Cm/Eb | Ab | G7/B | Cm | Fm/Ab | Dm7b5 | G7 |
        Fm | Bb7 | Eb | Ab | F#dim7 | G | Ab | G7 |
        Cm | Db/C | Cm | Bdim7/C | Em | Cm/Eb | Ab7 | G7 |
        Cm | F#dim7 | G7 | G7""", vorlauf=8, grund="C2", hall=2.4)
    s.dynamik((1, 0.86), (8.9, 0.95), (9, 0.92), (16.9, 1.0), (17, 0.84), (24.9, 1.0), (25, 0.70), (32.9, 1.0), (33, 0.96), (36.9, 1.08))
    A, A2, B, C, D = T(1, 8), T(9, 16), T(17, 24), T(25, 32), T(33, 36)
    auftakt(s, "Cm", wirbel=4)
    f = s.spur("Auftakt Lauf", "streicher", 1, -19, 0.4)
    for i, n in enumerate("G3 Ab3 B3 C4 D4 Eb4 F4 G4 Ab4 B4 C5 D5 Eb5 F5 G5 B5".split()):
        f.note(-4 + i * 0.25, 0.23, n, 0.55 + i * 0.028)
    s.spur("Auftakt Wind", "wind", 1, -22, 0.4).note(-8, 7.5, 0, 1.0)

    ruf = s.spur("Rufe", "horn", 1, -17.5, 0.42, melodie=True, stimmen=5)
    ruf.spiele(1, """G4:1! C5:1 Eb5:1.5! D5:.5 | C5:3 G4:1 | Ab4:1! C5:1 Eb5:2! | D5:3 B4:1 | G4:1! C5:1 Eb5:1 G5:1! | Ab5:2! G5:1 F5:1 |
        F5:1.5! Eb5:.5 D5:1 Ab4:1 | G4:2! B4:1 D5:1""", 0.88)
    ruf.spiele(17, """C5:1.5! Ab4:.5 F4:1 C5:1 | D5:1.5! Bb4:.5 F5:1 D5:1 | Eb5:1.5! Bb4:.5 G5:1 Eb5:1 | C5:1.5! Eb5:.5 Ab5:2! | A5:1.5! F#5:.5 Eb5:1 C5:1 |
        B4:1.5! D5:.5 G5:2! | Ab5:1! G5:.5 F5:.5 Eb5:1 C5:1 | D5:2! F5:1 B4:1""", 0.86)
    tr = s.spur("Trompeten", "trompete", 1, -18.5, 0.38, melodie=True)
    tr.spiele(9, """C5:.5! G4:.5 C5:1 Eb5:1.5! D5:.5 | Eb5:.5! C5:.5 G5:3! | Ab5:1! Eb5:1 C5:1 Eb5:1 | F5:2! D5:1 B4:1 | C5:.5! G4:.5 C5:1 Eb5:1 G5:1! | Ab5:1.5! G5:.5 F5:1 C5:1 |
        Ab5:1! F5:1 D5:1 F5:1 | G5:2! F5:1 D5:1""", 0.86)
    auge = s.spur("Auge des Sturms", "streicher", 1, -18.5, 0.5, melodie=True)
    auge.spiele(25, """C5:2 Eb5:2 | F5:2 Db5:2 | Eb5:2 G5:2 | Ab5:2 F5:1 D5:1 | G5:2 B5:2 | C6:2! G5:2 | Gb5:2! Eb5:1 C5:1 | B4:1! D5:1 F5:1 B5:1!""", 0.85)
    tr.spiele(33, "C5:.5!* C5:.5* r:1 Eb5:.5!* Eb5:.5* G5:1! | A5:.5!* A5:.5* r:1 F#5:.5!* Eb5:.5* C5:1 | B4:.5!* D5:.5* G5:.5* B5:.5* r:1 G5:1! | F5:1! D5:1 B4:1 G4:1", 0.92)
    ruf.doppel(tr, 0, D, 0.95)
    s.spur("Hörner unten", "horn", 1, -22, 0.4).doppel(tr, -12, A2, 0.9).doppel(auge, -12, T(29, 32), 0.9)
    auf = [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 4, 3, 2, 1]
    welle = [0, 2, 1, 3, 2, 4, 3, 5, 4, 6, 5, 4, 3, 2, 1, -1]
    ab = [7, 6, 5, 4, 5, 4, 3, 2, 3, 2, 1, 0, 1, 2, 3, 5]
    dreh = [0, 1, 0, -1, 0, 1, 2, 3, 4, 3, 4, 5, 4, 3, 2, 1]
    s.spur("Sturmläufe", "streicher", 1, -18.5, 0.32, locker=0.004).laeufe([*A, *A2], "C D Eb F G Ab B", 72, [auf, dreh, ab, welle], 0.82).laeufe(B, "C D Eb F G Ab Bb", 74, [welle, auf, ab, dreh], 0.8)
    s.spuren[-1].laeufe(D, "C D Eb F G Ab B", 74, [auf, ab, dreh, list(range(16))], 0.92)
    s.spur("Bratschen", "streicher", 1, -23, 0.35, mitte=0.35, breite=0.5).begleitung(C, "0121012101210121", 60, 0.75, 0.8)
    s.spur("Galopp", "baesse", 1, -18.5, 0.2, locker=0.003).bass([*A, *A2, *B], "1.111.111.111.11", 36, 0.86, 0.75).bass(D, "1.111.111.111.11", 36, 0.95, 0.75).bass(C, "1-------1---5---", 36, 0.8)
    s.spur("Zupfbass", "zupfbass", 1, -20.5, 0.12, locker=0.003).bass([*A, *A2, *B, *D], "1...5.8.", 31, 0.88)
    s.spur("Tuba", "tuba", 1, -21.5, 0.3).bass([*A, *A2, *B], "1---1-5-", 31, 0.8, fuellung={4: "1---1111", 12: "1---1111"}).bass(C, "1-------", 31, 0.8).bass(D, "1.1.1.1.", 31, 0.95, 0.6)
    pk = s.spur("Pauken", "pauke", 1, -19.5, 0.35, locker=0.003)
    pk.bass([*A, *A2, *B], "1.......", 41, 0.85, fuellung={4: "1...1.11", 8: "1.1.1111", 12: "1...1.11", 16: "1.111111", 20: "1...1.11", 24: "1.111111"}).bass(D, "1.11..1.", 41, 0.95)
    pk.wirbel_bass(T(31, 32), 0.25, 0.95, 5)
    s.spur("Donner", "taiko", 1, -19, 0.4, locker=0.003).schlag([*A, *A2, *B], "X.....x.x...x...", 0.85, {8: "X...X...X.X.XXXX", 16: "X...X...X.X.XXXX", 24: "X...X...X.X.XXXX"}).schlag(C, "X.......", 0.9).schlag(D, "X.x...X.X.x.X.X.", 0.95)
    s.spur("Kleine Trommel", "kleine_trommel", 1, -26, 0.25).schlag([*A, *A2, *B, *D], "..x...x...x..,xx", 0.75).schlag(T(29, 32), "..o...o...o..,oo", 0.7)
    s.spur("Wind", "wind", 1, -26, 0.4)
    for t in range(1, 34, 4):
        s.spuren[-1].note(s.start(t), 14, 0, 0.75 if t != 25 else 1.0)
    s.spur("Gong", "tamtam", 1, -26, 0.4).note(s.start(25), 4, 0, 0.9)
    einsaetze(s, (1, 9, 17, 25, 33), 3.0)

    s.spur("Zweite Trompete", "trompete", 2, -21, 0.38).zweite(tr, None, 3, 0.9).doppel(ruf, 0, A, 0.85).zweite(ruf, B, 3, 0.85)
    s.spur("Posaunen", "posaune", 2, -20.5, 0.35, knurren=0.7).akkorde([*A, *A2, *B], "x..x..x.", 53, 3, 0.9, 0.55).akkorde(C, "X-------", 53, 3, 0.8).akkorde(D, "X.x...X.", 53, 4, 0.95, 0.6)
    s.spur("Gegenläufe", "streicher", 2, -21.5, 0.32, mitte=0.4, breite=0.5).laeufe([*A, *A2, *B, *D], "C D Eb F G Ab B", 63, [ab, welle, auf, dreh], 0.8).begleitung(C, "0.1.2.1.0.1.2.1.", 72, 0.7, 0.6)
    s.spur("Chor", "chor", 2, -22, 0.55).akkorde([*A, *A2, *B, *D], "X-------", 63, 4, 0.8).akkorde(C, "X-------", 65, 4, 0.75)
    s.spur("Taiko", "taiko", 2, -18.5, 0.35, locker=0.004).schlag([*A, *A2, *B, *D], "X.xxX.xxX.xxX.xx", 0.92).schlag(C, "X...x...X...x.x.", 0.85)
    s.spur("Trommelwind", "kleine_trommel", 2, -24, 0.3).schlag([*A, *A2, *B, *D], "x.xxX.xxx.xxX.xx", 0.85).wirbel(s.start(29), s.start(33), 0.1, 0.9, 6)
    einsaetze(s, (5, 13, 21, 29), 2.0, 2, 0.75)

    s.spur("Rennende Trommeln", "trommel", 3, -19.5, 0.22).schlag([*A, *A2, *B, *D], "XxxXxxXxXxxXxxXx", 0.9).schlag(C, "XoooXoooXoooXxxx", 0.85)
    s.spur("Blitze", "xylofon", 3, -24, 0.35).laeufe([*A, *A2, *B, *D], "C D Eb F G Ab B", 84, [auf, dreh, ab, welle], 0.85)
    s.spur("Geigen oben", "streicher", 3, -20, 0.45).doppel(ruf, 12, [*A, *B], 0.95).doppel(tr, 12, A2, 0.95).doppel(auge, 12, C, 0.95)
    s.spur("Chor hoch", "chor", 3, -20.5, 0.55).oberstimme(range(1, 37), (2, 1, 1), 75, 0.9)
    s.spur("Glocken", "glocke", 3, -24.5, 0.5).bass(range(1, 37), "1---5---", 48, 0.8)
    s.spur("Blech voll", "posaune", 3, -20.5, 0.35, knurren=0.8).doppel(ruf, -12, [*A, *B], 0.95).doppel(tr, -12, A2, 0.95)
    s.spur("Becken schnell", "becken", 3, -25.5, 0.25).schlag([*A, *A2, *B, *D], "x...x...", 0.75)
    return s


def vulkan_koenig():
    """Schmiede im Berg: schwere Trommeln, Amboss und Blech in D-Phrygisch (der Halbton Es-D macht es heiß)."""
    s = Stueck(4, "Vulkan-König", 100, """
        Dm | Eb/D | Dm | Cm | Dm | Eb | Cm | D |
        Gm | Eb | Ebm | Bbm | Gb | Cm7b5 | Eb | D |
        Dm | Eb/D | Dm | Eb/D | F | Ab | Eb | D7b9""", vorlauf=4, grund="D2", hall=2.5)
    s.dynamik((1, 0.88), (8.9, 1.0), (9, 0.80), (16.9, 1.02), (17, 0.86), (21, 0.9), (24.9, 1.08))
    A, B, C = T(1, 8), T(9, 16), T(17, 24)
    auftakt(s, "Dm", wirbel=2)
    s.spur("Auftakt Riff", "horn", 1, -18, 0.4).note(-1.5, 0.45, "D3", 0.8).note(-1, 0.45, "F3", 0.85).note(-0.5, 0.45, "Eb3", 0.95)

    mel = s.spur("Melodie", "posaune", 1, -17, 0.32, melodie=True, stimmen=5, knurren=0.7)
    mel.spiele(1, """D4:1.5! Eb4:.5 D4:1 A3:1! | Eb4:1.5! F4:.5 G4:1 Eb4:1! | F4:1.5! Eb4:.5 D4:1 A4:1! | G4:1! Eb4:1 C4:2 |
        A4:1.5! Bb4:.5 A4:1 F4:1! | G4:1.5! F4:.5 Eb4:1 Bb4:1! | C5:1.5! Bb4:.5 G4:1 Eb4:1 | D4:1! F#4:1 A4:2!""", 0.9)
    ho = s.spur("Hörner", "horn", 1, -17.5, 0.42, melodie=True, stimmen=5)
    ho.spiele(9, """Bb4:1.5! A4:.5 G4:1 D5:1! | Eb5:2! Bb4:1 G4:1 | Gb4:1.5! Ab4:.5 Bb4:1 Eb5:1! | Db5:2! Bb4:1 F4:1 |
        Gb4:1.5! Ab4:.5 Bb4:1 Db5:1! | Eb5:2! C5:1 Gb4:1 | G4:1! Bb4:1 Eb5:1.5! D5:.5 | D5:2! A4:1 F#4:1""", 0.88)
    # Frage der Trommeln, Antwort vom Blech
    mel.spiele(17, """D4:.5!* r:1 D4:.25* D4:.25* Eb4:.5!* D4:.5* r:1 | Eb4:.5!* r:1 Eb4:.25* Eb4:.25* G4:.5!* Eb4:.5* r:1 |
        F4:.5!* r:1 F4:.25* F4:.25* A4:.5!* F4:.5* r:1 | G4:.5!* r:1 G4:.25* G4:.25* Bb4:.5!* G4:.5* r:1 |
        A4:1! C5:1 F4:2! | C5:1! Eb5:1 Ab4:2! | Bb4:1! Eb5:1 G4:2! | A4:1! D5:1 F#4:1! C4:1""", 0.95)
    ho.doppel(mel, 0, A, 0.85).doppel(mel, 0, C, 0.95)
    s.spur("Tuba", "tuba", 1, -19.5, 0.28).doppel(mel, -12, A, 0.95).bass([*B, *T(21, 24)], "1---1.1.", 29, 0.9).doppel(mel, -12, T(17, 20), 1.0)
    s.spur("Glut", "baesse", 1, -18.5, 0.2, locker=0.003).bass(A, "1.11.11.1.111.11", 26, 0.88, 0.7).bass(B, "1.11.11.5.111.11", 26, 0.82, 0.7).bass(T(21, 24), "1111111111111111", 26, 0.85, 0.7)
    s.spur("Tiefe Celli", "baesse", 1, -21, 0.25, mitte=0.2).begleitung([*A, *B], "0.10.01.0.10.021", 38, 0.8, 0.7)
    s.spur("Orgelpunkt", "zittern", 1, -25, 0.45).akkorde([*A, *B], "X-------", 57, 3, 0.75).akkorde(T(21, 24), "X-------", 60, 4, 0.85)
    s.spur("Taiko groß", "taiko", 1, -16.5, 0.38, locker=0.003).schlag([*A, *B], "X..x..X.X.x...x.", 0.95, {4: "X..x..X.X.x.XXXX", 8: "X..X..X.XxXxXXXX", 12: "X..x..X.X.x.XXXX", 16: "X.X.X.XXXXXXXXXX"})
    s.spuren[-1].schlag(T(17, 20), "X..xx.x...XxXxXx", 1.0).schlag(T(21, 24), "X..x..X.X..x..X.", 0.95, {24: "X.X.XXXXXXXXXXXX"})
    s.spur("Trommeln Antwort", "trommel", 1, -22, 0.3).schlag(T(17, 20), "..xoxxoxXxoxXxxx", 0.9).schlag([*A, *B], "..o...o...o.oo..", 0.7)
    s.spur("Große Trommel", "grosse_trommel", 1, -19.5, 0.3, locker=0.002).schlag(range(1, 25), "X.......x.......", 0.95)
    pk = s.spur("Pauken", "pauke", 1, -20, 0.35)
    pk.bass([*A, *B, *T(21, 24)], "1..1....", 38, 0.9, fuellung={8: "1..11111", 16: "1.111111", 24: "11111111"})
    s.spur("Amboss", "amboss", 1, -26, 0.4, locker=0.002).schlag([*A, *B], "....X.......X...", 0.85, {8: "....X...X.X.X.X."}).schlag(T(17, 20), "....X.......X.X.", 0.95).schlag(T(21, 24), "..x...x...x...x.", 0.85)
    s.spur("Beben", "tamtam", 1, -25, 0.4).note(s.start(1), 4, 0, 0.7).note(s.start(9), 4, 0, 0.8).note(s.start(17), 4, 0, 0.9)
    einsaetze(s, (1, 9, 17, 21), 2.0)

    s.spur("Trompeten", "trompete", 2, -20, 0.38).doppel(mel, 12, A, 0.9).zweite(ho, B, 3, 0.95).doppel(mel, 12, T(17, 20)).zweite(mel, T(21, 24), 3)
    s.spur("Heiße Geigen", "zittern", 2, -22, 0.4).akkorde(range(1, 25), "X---X---", 70, 4, 0.8)
    s.spur("Chor", "chor", 2, -21, 0.5).akkorde([*A, *B, *T(21, 24)], "X---X---", 60, 4, 0.85).akkorde(T(17, 20), "X.....X-", 62, 4, 0.95)
    s.spur("Taiko rollt", "taiko", 2, -18.5, 0.35, mitte=0.2, locker=0.005).schlag([*A, *B, *T(21, 24)], "XxxoXxxoXxxoXxxx", 0.88).schlag(T(17, 20), "Xx.xXx.xXxxxXxXx", 0.9)
    s.spur("Marschtrommel", "kleine_trommel", 2, -24.5, 0.28).schlag(range(1, 25), "o.xxo.x.o.xxo.xx", 0.85, {8: "xxxxxxxxXXXXXXXX", 16: "xxxxxxxxXXXXXXXX"})
    s.spur("Stöße", "posaune", 2, -21.5, 0.35, knurren=0.9).akkorde([*A, *B], "x.....x.x.......", 50, 3, 0.9, 1.4).akkorde(T(21, 24), "x..x..x.", 50, 4, 0.95, 0.6)
    einsaetze(s, (5, 13, 19), 1.0, 2, 0.75)

    s.spur("Lavaläufe", "streicher", 3, -19.5, 0.35).laeufe(range(1, 25), "D Eb F G A Bb C", 74, [[0, 1, 2, 3, 2, 3, 4, 5, 4, 5, 6, 7, 6, 5, 4, 2], [7, 6, 5, 4, 5, 4, 3, 2, 3, 2, 1, 0, 1, 2, 3, 4]], 0.85)
    s.spur("Rennende Trommeln", "trommel", 3, -18.5, 0.25).schlag(range(1, 25), "XoxoxoxoXoxoxoxoXoxoxoxoXoxoXxXx", 0.9)
    s.spur("Glocken", "glocke", 3, -23.5, 0.5).bass(range(1, 25), "1---5---", 50, 0.9)
    s.spur("Chor hoch", "chor", 3, -20, 0.55).oberstimme(range(1, 25), (1, 1, 2), 74, 0.95)
    s.spur("Trompeten oben", "trompete", 3, -21, 0.4).doppel(ho, 12, B, 0.9).oberstimme([*A, *C], (1.5, .5, 1, 1), 77, 0.9)
    s.spur("Amboss schnell", "amboss", 3, -26, 0.35, mitte=-0.4).schlag(range(1, 25), "..x...x...x...x.", 0.9)
    s.spur("Becken schnell", "becken", 3, -25, 0.25).schlag(range(1, 25), "x...x...", 0.85)
    return s


def krake_krakus():
    """Tiefsee im 6/8-Takt: das Blech wälzt sich wie Dünung, darüber der Chor der Ertrunkenen (sie winken aber freundlich)."""
    s = Stueck(5, "Krake Krakus", 198, """
        Dm | Dm/C | Bb | A7 | Gm | Dm/F | Edim7 | A7 |
        F | C/E | Db | Ab | Bbm | Gm7b5 | Edim7 | A7 |
        Dm | A7/C# | Dm7/C | G/B | Gm/Bb | Dm/A | E7/G# | A7 |
        Dm | Eb/D | Dm | C#dim7/D | Bb | Gm | Edim7 | A7""", schlaege=6, vorlauf=9, grund="D2", hall=3.4)
    s.dynamik((1, 0.80), (8.9, 0.92), (9, 0.82), (16.9, 1.0), (17, 0.88), (24.9, 1.04), (25, 0.74), (28.9, 0.84), (32.9, 1.06))
    A, B, C, D, E = T(1, 8), T(9, 16), T(17, 24), T(25, 28), T(29, 32)
    auftakt(s, "Dm", wirbel=5)
    u = s.spur("Auftakt Sog", "horn", 1, -18, 0.5)
    u.note(-6, 2.8, "D3", 0.7, biegung=[-5, 0, 0]).note(-3, 2.9, "A3", 0.9, biegung=[-4, 0, 0])

    mel = s.spur("Tiefes Blech", "posaune", 1, -17.5, 0.42, melodie=True, stimmen=5)
    mel.spiele(1, "D4:3! F4:2 E4:1 | D4:3! A3:3 | Bb3:3! D4:2 F4:1 | E4:3! C#4:3 | G4:3! Bb4:2 A4:1 | A4:3! F4:3 | G4:2! E4:1 Bb3:3 | A3:3! C#4:2 E4:1", 0.86)
    tu = s.spur("Tuba Ungeheuer", "tuba", 1, -18.5, 0.4, melodie=True, stimmen=3)
    tu.spiele(25, "D3:4! F3:2 | Eb3:4! Bb2:2 | A3:4! F3:2 | G3:3! E3:1 Bb2:1 C#3:1", 0.95, schleifen=180)
    ho = s.spur("Hörner", "horn", 1, -18, 0.48, melodie=True, stimmen=5)
    ho.spiele(9, "A4:3! C5:3 | G4:3! C5:2 E5:1 | F5:4! Db5:2 | Eb5:4! C5:2 | Db5:3! F5:2 Db5:1 | Db5:3! Bb4:3 | Bb4:2! G4:1 E4:2 G4:1 | A4:3! C#5:2 E5:1", 0.85)
    st = s.spur("Strudel", "streicher", 1, -18, 0.42, melodie=True)
    st.spiele(17, "F5:2! E5:1 D5:3 | E5:2! C#5:1 A4:3 | D5:2! C5:1 A4:3 | B4:2! D5:1 G5:3 | Bb4:2! D5:1 G5:3 | F5:2! D5:1 A4:3 | G#4:2! B4:1 E5:2 D5:1 | C#5:3! A4:3", 0.88)
    ho.spiele(29, "D4:3! F4:3 | G4:3! Bb4:3 | Bb4:3! C#5:3 | E5:3! C#5:2 A4:1", 0.95)
    ho.doppel(st, -12, C, 0.85)
    st.doppel(ho, 12, E, 0.9)
    s.spur("Wellen Harfe", "harfe", 1, -21, 0.5, locker=0.004).begleitung([*A, *C, *E], "012343", 50, 0.8).begleitung(B, "012345432101", 53, 0.75).begleitung(D, "0.1.2.", 50, 0.7)
    s.spur("Wellen Celli", "baesse", 1, -20.5, 0.35, locker=0.005).begleitung([*A, *B, *C, *E], "012321", 38, 0.82, 0.9)
    s.spur("Grund", "baesse", 1, -20, 0.3).bass([*A, *B, *C, *E], "1--5--", 26, 0.88).bass(D, "1-----", 26, 0.9)
    s.spur("Zupfbass", "zupfbass", 1, -21, 0.15, locker=0.003).bass([*A, *B, *C, *E], "1..5.8", 26, 0.85)
    s.spur("Tuba", "tuba", 1, -21.5, 0.35).bass([*A, *B, *C, *E], "1-----", 29, 0.8)
    s.spur("Tiefer Chor", "chor_oh", 1, -22, 0.6).akkorde(A, "X-----", 53, 3, 0.8).akkorde([*B, *C, *E], "X-----", 57, 4, 0.8).akkorde(D, "X-----", 50, 3, 0.95)
    pk = s.spur("Pauken", "pauke", 1, -19, 0.4)
    pk.bass([*A, *B, *C], "1.....", 38, 0.9, fuellung={4: "1..1.1", 8: "1..111", 12: "1..1.1", 16: "1.1111", 20: "1..1.1", 24: "111111"}).bass(D, "1..1..", 38, 0.95)
    pk.wirbel_bass(E, 0.25, 1.0, 2)
    s.spur("Taiko", "taiko", 1, -18.5, 0.42, locker=0.004).schlag([*A, *B, *C, *E], "X..x..", 0.85, {8: "X..xxX", 16: "X.xXXX", 24: "X.XXXX", 32: "XXXXXX"}).schlag(D, "X...x.", 1.0)
    s.spur("Dünung", "wind", 1, -28, 0.5)
    for t in range(1, 32, 2):
        s.spuren[-1].note(s.start(t), 11, 0, 0.8)
    s.spur("Gong", "tamtam", 1, -25, 0.5)
    for t in (1, 9, 17, 25, 27):
        s.spuren[-1].note(s.start(t), 4, 0, 0.75)
    # Wale
    w = s.spur("Walgesang", "okarina", 1, -25, 0.8, stimmen=2, verstimmt=12, vibrato=(4, 45, 0.2), an=0.4, ab=0.5)
    w.note(s.start(25) + 1, 5, "A5", 0.7, biegung=[-7, -2, 0, 0, -4]).note(s.start(26) + 2, 4, "G5", 0.7, biegung=[0, 1, 3, -5]).note(s.start(27) + 1, 5, "D6", 0.75, biegung=[-9, -2, 0, -1, -7]).note(s.start(28) + 2, 4, "E5", 0.7, biegung=[2, 0, -1, -6])
    einsaetze(s, (1, 9, 17, 29), 5.0)

    s.spur("Chor", "chor", 2, -19.5, 0.6).doppel(mel, 12, A, 0.9).zweite(mel, A, 4, 0.7).doppel(ho, 0, B, 0.95).zweite(ho, B, 4, 0.7).akkorde([*C, *D, *E], "X-----", 64, 4, 0.85)
    s.spur("Brandung", "streicher", 2, -20.5, 0.38).begleitung([*A, *B, *C, *E], "012343212343", 62, 0.78, 0.85).begleitung(D, "0.1.2.1.2.1.", 62, 0.7, 0.6)
    s.spur("Trompeten", "trompete", 2, -21.5, 0.42).zweite(ho, None, 3, 0.85).doppel(st, 0, C, 0.85).doppel(mel, 12, A, 0.8)
    s.spur("Taiko Wellen", "taiko", 2, -18, 0.4, mitte=-0.1, locker=0.005).schlag([*A, *B, *C, *E], "X..x.xX..x.x", 0.92, {16: "X.xX.xX.XXXX", 24: "X.xX.xX.XXXX", 32: "XxXxXxXXXXXX"}).schlag(D, "X.....x.x...", 0.95)
    s.spur("Kleine Trommel", "kleine_trommel", 2, -25, 0.3).schlag([*A, *B, *C, *E], "o..xo.o..xox", 0.85).wirbel(s.start(27), s.start(29), 0.1, 0.8, 3)
    s.spur("Posaunen", "posaune", 2, -21.5, 0.4).akkorde([*B, *C, *E], "X--x--", 52, 3, 0.85, 0.85)
    einsaetze(s, (5, 13, 21, 25), 3.0, 2, 0.75)

    s.spur("Rennende Trommeln", "trommel", 3, -19, 0.28).schlag([*A, *B, *C, *E], "XooxooXooxxx", 0.9).schlag(D, "XoooooXoxoxx", 0.85)
    s.spur("Gischt", "streicher", 3, -20.5, 0.42).laeufe([*A, *B, *C, *E], "D E F G A Bb C", 81, [[0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1], [7, 6, 5, 4, 3, 2, 3, 4, 3, 2, 1, 0]], 0.85)
    s.spur("Sirenen", "chor", 3, -20, 0.65).oberstimme(range(1, 33), (3, 3), 77, 0.9)
    s.spur("Schiffsglocke", "glocke", 3, -23.5, 0.6).bass(range(1, 33), "1--5--", 50, 0.85)
    s.spur("Ungeheuer", "posaune", 3, -20, 0.4, knurren=1.0).doppel(mel, -12, A).bass([*B, *C, *D, *E], "1--5-1", 38, 0.95, 0.85)
    s.spur("Trompeten oben", "trompete", 3, -21.5, 0.45).doppel(ho, 12, B, 0.85).doppel(st, 0, C).oberstimme([*A, *D, *E], (3, 2, 1), 76, 0.85)
    s.spur("Becken schnell", "becken", 3, -25.5, 0.3).schlag([*A, *B, *C, *E], "x..x..", 0.8)
    return s


def schattendrache():
    """Dunkles Epos in fis-Moll. Im Mittelteil wandert jeder Akkord nur um einen Ton weiter: D, Dm, B, Bm, Ges, fis."""
    s = Stueck(6, "Schattendrache", 92, """
        F#m | D | Bm | C#7 | F#m | D/F# | G | C#7 |
        D | Dm | Bb | Bbm | Gb | F#m | G#dim7 | C#7 |
        F#m | G/F# | F#m | Cdim7/F# | Bm | D | G#m7b5 | C#7""", vorlauf=4, grund="F#1", hall=3.8)
    s.dynamik((1, 0.76), (8.9, 0.92), (9, 0.80), (13, 0.9), (16.9, 1.06), (17, 0.92), (24.9, 1.12))
    A, B, C = T(1, 8), T(9, 16), T(17, 24)
    auftakt(s, "F#m", wirbel=2)
    s.spur("Auftakt Chor", "chor", 1, -18, 0.6).note(-4, 1.8, "F#3", 0.9).note(-4, 1.8, "C#4", 0.9).note(-4, 1.8, "A4", 0.9).note(-1, 0.95, "G3", 0.9).note(-1, 0.95, "D4", 0.9).note(-1, 0.95, "B4", 0.95)

    mel = s.spur("Melodie", "horn", 1, -17.5, 0.5, melodie=True, stimmen=6)
    mel.spiele(1, """F#4:2! A4:1 G#4:1 | F#4:2! D5:1.5 C#5:.5 | B4:2! D5:1 F#5:1 | F5:2! C#5:2 | F#5:1.5! E5:.5 C#5:1 A4:1 | D5:1.5! C#5:.5 A4:1 F#4:1 |
        G4:1! B4:1 D5:2! | C#5:1! B4:1 G#4:1 F4:1""", 0.85)
    po = s.spur("Posaunen Kampf", "posaune", 1, -17.5, 0.4, melodie=True, stimmen=5, knurren=0.7)
    po.spiele(17, """F#3:.75! F#3:.25 A3:1 C#4:1.5! B3:.5 | B3:.75! B3:.25 D4:1 G3:2! | A3:.75! A3:.25 C#4:1 F#4:1.5! E4:.5 | Eb4:1! C4:1 A3:1 F#3:1 |
        D4:1.5! C#4:.5 B3:1 F#4:1! | F#4:1.5! E4:.5 D4:1 A4:1! | G#4:1! F#4:1 D4:1 B3:1 | C#4:1! F4:1 G#4:2!""", 0.95)
    mel.doppel(po, 12, C, 0.88)
    ch = s.spur("Chor", "chor", 1, -17.5, 0.62, melodie=True, stimmen=11)
    ch.spiele(9, "F#5:2! D5:1 A4:1 | F5:2! D5:1 A4:1 | F5:2! D5:1 Bb4:1 | F5:2! Db5:1 Bb4:1 | Gb5:2! Db5:1 Bb4:1 | F#5:2! C#5:1 A4:1 | F5:1! D5:1 B4:1 G#4:1 | G#4:1! C#5:1 F5:1 G#5:1!", 0.88)
    s.spur("Männerchor", "chor_oh", 1, -21.5, 0.6).akkorde(A, "X-------", 54, 4, 0.8).akkorde([*B, *C], "X-------", 55, 4, 0.85)
    s.spur("Orgel", "orgel", 1, -24.5, 0.55).akkorde(T(5, 16), "X-------", 57, 3, 0.75)
    s.spur("Orgelpedal", "pedal", 1, -22.5, 0.4).bass([*T(4, 8), *B], "1-------", 30, 0.8)
    s.spur("Schuppen", "baesse", 1, -19, 0.25, locker=0.003).begleitung([*A, *B], "0.010.010.010.12", 42, 0.85, 0.75).bass(C, "1.111.111.115.11", 30, 0.95, 0.75)
    s.spur("Tiefe", "baesse", 1, -21, 0.3).bass([*A, *B], "1---1---", 30, 0.85).bass(C, "1-------", 30, 0.9)
    s.spur("Geigenhimmel", "zittern", 1, -24.5, 0.5).akkorde([*A, *B, *C], "X-------", 66, 4, 0.75)
    s.spur("Taiko", "taiko", 1, -17, 0.45, locker=0.004).schlag([*A, *B], "X.....x.X..x..x.", 0.92, {4: "X.....x.X.x.XxXX", 8: "X..X..X.X.X.XXXX", 12: "X.....x.X.x.XxXX", 16: "X.X.X.XxXXXXXXXX"}).schlag(C, "X..xX.x.X.xxX.x.", 1.0, {24: "X.X.XXX.XXXXXXXX"})
    s.spur("Große Trommel", "grosse_trommel", 1, -19.5, 0.4, locker=0.002).schlag(range(1, 25), "X.......X.....x.", 0.9)
    pk = s.spur("Pauken", "pauke", 1, -19.5, 0.42)
    pk.bass([*A, *B, *C], "1...1...", 42, 0.88, fuellung={4: "1...1115", 8: "1.1.1111", 12: "1...1115", 16: "11111111", 20: "1.1.1115", 24: "11111111"})
    s.spur("Gong", "tamtam", 1, -24, 0.5)
    for t in (1, 5, 9, 13, 17, 21):
        s.spuren[-1].note(s.start(t), 4, 0, 0.75)
    s.spur("Glocke fern", "glocke", 1, -25, 0.7).note(0, 4, "F#3", 0.8).note(s.start(5), 4, "F#3", 0.8).note(s.start(9), 4, "D3", 0.8).note(s.start(13), 4, "F#3", 0.8)
    einsaetze(s, (1, 9, 17), 3.0)

    s.spur("Flügelschlag", "streicher", 2, -20, 0.4).begleitung([*A, *B], "0121232101212321", 66, 0.8, 0.85).laeufe(C, "F# G# A B C# D E", 73, [[0, 1, 2, 3, 2, 3, 4, 5, 4, 5, 6, 7, 6, 4, 2, 1], [7, 5, 4, 2, 5, 4, 2, 0, 4, 2, 1, 0, 1, 2, 4, 5]], 0.85)
    s.spur("Trompeten", "trompete", 2, -20, 0.45).zweite(mel, A, 3, 0.95).zweite(ch, B, 3, 0.95).doppel(po, 12, C, 0.95)
    s.spur("Chor dazu", "chor", 2, -20, 0.62).doppel(mel, 0, A, 0.95).akkorde(C, "X---X---", 64, 4, 0.92).zweite(ch, B, 5, 0.9)
    s.spur("Posaunen", "posaune", 2, -21, 0.4, knurren=0.7).akkorde([*A, *B], "X--.x-x-", 54, 3, 0.9, 0.85)
    s.spur("Marschtrommel", "kleine_trommel", 2, -23.5, 0.35).schlag(range(1, 25), "o.xxo.o.o.xxoxxx", 0.88, {8: "xxxxxxxxXXXXXXXX", 16: "xxxxxxxxxxxxxxxxXXXXXXXXXXXXXXXX", 24: "xxxxxxxxxxxxxxxxXXXXXXXXXXXXXXXX"})
    s.spur("Taiko rollt", "taiko", 2, -18, 0.42, mitte=0.15, locker=0.006).schlag(range(1, 25), "X.xxX.x.X.xxX.xx", 0.95)
    einsaetze(s, (5, 13, 21), 2.0, 2, 0.8)

    s.spur("Volles Werk", "orgel", 3, -20.5, 0.55).akkorde(range(1, 25), "X---X---", 62, 4, 0.88)
    s.spur("Rennende Trommeln", "trommel", 3, -18.5, 0.3).schlag(range(1, 25), "XoxoxoxoXoxoxoxoXoxoxoxoXxxxXxXx", 0.9)
    s.spur("Drachenfeuer", "streicher", 3, -19.5, 0.45).doppel(mel, 12, A, 0.95).doppel(ch, 12, B, 0.95).oberstimme(C, (1, 1, 1, 1), 86, 0.9)
    s.spur("Chor hoch", "chor", 3, -20, 0.65).oberstimme(range(1, 25), (2, 1, 1), 76, 0.95)
    s.spur("Glocken", "glocke", 3, -22.5, 0.6).bass(range(1, 25), "1---5---", 54, 0.9)
    s.spur("Blech tief", "posaune", 3, -20, 0.4, knurren=1.0, stimmen=5).doppel(mel, -12, A, 0.95).doppel(ch, -24, B, 0.95).doppel(po, -12, C)
    s.spur("Becken schnell", "becken", 3, -24.5, 0.3).schlag(range(1, 25), "x.......x.......", 0.9)
    return s


PAPA = """
        Cm | Ab/C | Fm/C | G/B | Cm | Db | Bdim7/D | G7 |
        Cm | Ab | Fm | G7 | Cm/Eb | Db | F#dim7 | G7 |
        Cm | Eb/Bb | Ab | Abm | Cm/G | Dm7b5 | G7 | Bb7 |
        Ebm | B | F#m | D | Am | F | Dm7b5 | G7 |
        Eb | Eb | Bb7 | Bb7 | Ab | Eb/Bb | Bb7 | Eb |
        G7 | Ab/G | Bdim7/G | Cm/G | C#dim7/A | Dm/A | A7 | A7 |
        Dm | Bb | Gm | A7 | Dm/F | Eb | G#dim7 | A7 |
        Dm | F/C | Bb | Bbm | Gm | Eb | Ab7 | G7"""


def papa_kopf():
    """Das große Finale. Alles ist aus dem Kuckucksruf gebaut (zwei Töne abwärts): erst drohend in Moll auf der Orgel,
    in der Mitte vergisst sich Papa und spielt ihn auf der Kindertröte, danach kommt er einen Ton höher zurück."""
    s = Stueck(7, "Papa-Kopf", 144, PAPA, vorlauf=8, grund="C2", hall=3.6, laengen={40: 5})
    s.dynamik((1, 0.86), (8.9, 0.98), (9, 0.88), (16.9, 0.98), (17, 0.92), (24.9, 1.04), (25, 0.86), (32.9, 1.06), (33, 0.66), (40.9, 0.72),
              (41, 0.66), (48.9, 1.08), (49, 1.02), (56.9, 1.08), (57, 1.0), (64.9, 1.14))
    O, H1, H2, CH, P, ST, R1, R2 = T(1, 8), T(9, 16), T(17, 24), T(25, 32), T(33, 40), T(41, 48), T(49, 56), T(57, 64)
    KAMPF = [*H1, *H2, *CH, *R1, *R2]
    auftakt(s, "Cm", wirbel=4)
    q = s.spur("Auftakt Orgel", "orgel", 1, -16, 0.6)
    for n in ("C3", "G3", "C4", "Eb4", "G4", "C5"):
        q.note(-8, 3.2, n, 0.9)
    for i, n in enumerate("C6 B5 Ab5 G5 F5 Eb5 D5 C5 B4 Ab4 G4 F4 Eb4 D4 B3 G3".split()):
        q.note(-4 + i * 0.25, 0.25, n, 0.85)
    s.spur("Auftakt Chor", "chor", 1, -18, 0.6).note(-8, 3, "G4", 0.95).note(-8, 3, "C4", 0.95).note(-8, 3, "Eb5", 0.95)

    # I. Ouvertüre: Orgel und Chor (Kuckuck in Moll, halb so schnell)
    org = s.spur("Orgel Melodie", "orgel", 1, -17.5, 0.55, melodie=True)
    org.spiele(1, "G5:1 Eb5:3 | C5:1 Eb5:1 Ab5:2 | Ab5:1 F5:3 | D5:1 G5:1 B5:2 | C6:1 G5:3 | F5:1 Ab5:1 Db6:2 | D6:1 B5:1 Ab5:1 F5:1 | G5:1 B5:1 D6:2", 0.88)
    s.spur("Orgel Werk", "orgel", 1, -20, 0.55).akkorde(O, "X-------", 60, 4, 0.8).begleitung(O, "0121232101212321", 60, 0.6, 0.95)
    s.spur("Orgelpedal", "pedal", 1, -19, 0.45).bass(O, "1-------", 36, 0.9).bass(R1, "1---5---", 36, 0.9).bass(ST, "1-------", 31, 0.8)
    s.spur("Chor", "chor", 1, -19, 0.62).akkorde(O, "X-------", 62, 4, 0.88).akkorde(CH, "X-------", 60, 4, 0.85).akkorde(ST, "X-------", 60, 4, 0.8).akkorde(R1, "X---X---", 62, 4, 0.9)

    # II. Der Papa kommt! Kuckuck als Schlachtruf
    mel = s.spur("Trompeten", "trompete", 1, -17, 0.40, melodie=True, stimmen=4)
    thema = """G5:.5! Eb5:1.5! C5:.5 D5:.5 Eb5:1 | Ab5:.5! Eb5:1.5! C5:.5 D5:.5 Eb5:1 | F5:1.5! G5:.5 Ab5:1 C6:1! | B5:2! G5:1 D5:1 |
        G5:.5! Eb5:1.5! C5:.5 D5:.5 Eb5:1 | F5:.5! Db5:1.5! Ab4:.5 C5:.5 Db5:1 | Eb5:1! F#5:1 A5:1 C6:1! | B5:1.5! Ab5:.5 G5:1 F5:1"""
    thema2 = """C6:.5! G5:1.5! Eb5:.5 F5:.5 G5:1 | Bb5:.5! G5:1.5! Eb5:.5 F5:.5 G5:1 | C6:1.5! Bb5:.5 Ab5:1 Eb5:1 | B5:1.5! Bb5:.5 Ab5:1 Eb5:1 |
        G5:1! Eb5:.5 G5:.5 C6:2! | D6:1! C6:.5 Ab5:.5 F5:1 D5:1 | G5:1! B5:1 D6:1.5! B5:.5 | Bb5:1! Ab5:1 F5:1 D5:1"""
    mel.spiele(9, thema, 0.86).spiele(17, thema2, 0.88)
    hoe = s.spur("Hörner", "horn", 1, -18.5, 0.45, stimmen=5).doppel(mel, -12, [*H1, *H2], 0.95)
    # III. Chor: von Es-Moll in kleinen Terzen nach oben
    chm = s.spur("Chor Melodie", "chor", 1, -16.5, 0.6, melodie=True, stimmen=12)
    chm.spiele(25, "Bb4:1! Eb5:1 Gb5:2! | F#5:2! D#5:1 B4:1 | C#5:1! F#5:1 A5:2! | A5:2! F#5:1 D5:1 | E5:1! A5:1 C6:2! | C6:2! A5:1 F5:1 | Ab5:1! F5:1 D6:2! | D6:2! B5:1 G5:1", 0.9)
    s.spur("Geigen Chor", "streicher", 1, -20, 0.45).doppel(chm, 0, CH, 0.9)

    # IV. Papa vergisst sich: Kindertröte, Spieluhr, Hmpf-ta
    kaz = s.spur("Kindertröte", "troete", 1, -20, 0.22, melodie=True)
    kaz.spiele(33, "Bb4:1! G4:1! r:1 G4:.5 Ab4:.5 | Bb4:1! G4:1! r:2 | Ab4:1! F4:1! r:1 F4:.5 G4:.5 | Ab4:1! F4:1! r:2", 0.95)
    kaz.spiele(37, "C5:1! Ab4:1 C5:1 Eb5:1! | Bb4:1! G4:1 Eb4:1 G4:1 | F4:1! Ab4:1 D4:1 F4:1 | Eb4:1! r:4", 0.95)
    kuck = s.spur("Kuckuck", "okarina", 1, -21, 0.5)
    for t, a, b in ((34, "Bb5", "G5"), (36, "Ab5", "F5")):
        kuck.note(s.start(t) + 2, 0.45, a, 0.85).note(s.start(t) + 2.5, 0.9, b, 0.8)
    uhr = s.spur("Spieluhr", "spieluhr", 1, -20.5, 0.4)
    uhr.begleitung(T(33, 39), "0212 0212", 75, 0.85).doppel(kaz, 24, T(37, 39), 0.8)
    s.spur("Hmpf", "tuba", 1, -20, 0.2).bass(T(33, 39), "1-..5-..", 31, 0.85, 0.8).note(s.start(40), 0.4, "Eb2", 0.9)
    s.spur("Ta", "pizzicato", 1, -23, 0.3).akkorde(T(33, 39), "..x...x.", 63, 3, 0.85)
    s.spur("Teller", "rassel", 1, -31, 0.2).schlag(T(33, 39), "..x...x.", 0.8)
    # ... und dann kann er es nicht halten. Kurze, peinliche Stille.
    s.spur("PRÖÖT", "proet", 1, -17, 0.12).note(s.start(40) + 1.25, 1.35, "Bb1", 1.0)
    s.spur("Pling", "glockenspiel", 1, -24, 0.4).note(s.start(40) + 3.0, 1, "Bb6", 0.7)

    # V. Er wird grantig: Orgelpunkt, alles klettert
    stu = s.spur("Aufstieg", "streicher", 1, -18, 0.42, melodie=True)
    stu.spiele(41, "B4:1! D5:1 G5:1 F5:1 | C5:1! Eb5:1 Ab5:2! | D5:1! F5:1 Ab5:1 B5:1! | Eb5:1! G5:1 C6:2! | E5:1! G5:1 Bb5:1 C#6:1! | F5:1! A5:1 D6:2! | E5:1! A5:1 C#6:1 E6:1! | G5:1! E5:1 C#6:2!", 0.92)
    s.spur("Aufstieg Hörner", "horn", 1, -20, 0.45).doppel(stu, -12, ST, 0.95)
    # VI. Einen Ton höher und mit allem
    mel.spiele(49, thema, 0.96, versatz=2)
    mel.spiele(57, """D6:.5! A5:1.5! F5:.5 G5:.5 A5:1 | C6:.5! A5:1.5! F5:.5 G5:.5 A5:1 | D6:1.5! C6:.5 Bb5:1 F5:1 | C#6:1.5! C6:.5 Bb5:1 F5:1 |
        Bb5:1.5! A5:.5 G5:1 D5:1 | G5:1.5! F5:.5 Eb5:1 Bb5:1! | C6:1! Ab5:1 Gb5:1 Eb5:1 | D5:1! F5:1 G5:1 B5:1!""", 0.96)
    hoe.doppel(mel, -12, [*R1, *R2], 0.95)
    s.spur("Geigen Wiederkehr", "streicher", 1, -19, 0.42).doppel(mel, 0, [*R1, *R2], 0.95)

    # der Motor darunter
    s.spur("Motor", "streicher", 1, -20.5, 0.28, locker=0.004, mitte=-0.3, breite=0.6).begleitung([*H1, *H2, *R1, *R2], "0010 0121 0010 1232", 60, 0.82, 0.8)
    s.spur("Bässe", "baesse", 1, -18, 0.2, locker=0.003).bass([*H1, *H2, *R1, *R2], "1.111.111.111.55", 31, 0.9, 0.75).bass(CH, "1.1.1.1.1.1.5.5.", 31, 0.85, 0.7).bass(ST, "1111111111111111", 31, 0.8, 0.7)
    s.spur("Zupfbass", "zupfbass", 1, -21, 0.12, locker=0.003).bass(KAMPF, "1...8.5.", 31, 0.85)
    s.spur("Tuba", "tuba", 1, -20.5, 0.3).bass(KAMPF, "1---1-5-", 31, 0.85)
    s.spur("Posaunen", "posaune", 1, -21, 0.35, knurren=0.7).akkorde([*H1, *H2, *R1, *R2], "X--.x.x.", 54, 3, 0.85, 0.75).akkorde(CH, "X---X---", 54, 3, 0.8)
    pk = s.spur("Pauken", "pauke", 1, -18.5, 0.38, locker=0.003)
    pk.bass(O, "1.......", 38, 0.9, fuellung={4: "1.....11", 8: "1.111111"}).bass(KAMPF, "1..1..1.", 38, 0.9, fuellung={16: "1.111111", 24: "1.111111", 32: "1.111111", 56: "1.111111", 64: "11111111"})
    pk.wirbel(s.start(45), s.start(49), 0.25, 1.0, 5, ton("A2"))
    for i in range(4):
        pk.note(s.start(40) + 4 + i * 0.25, 0.25, "G2", 0.55 + 0.14 * i)
    s.spur("Taiko", "taiko", 1, -17, 0.40, locker=0.004).schlag(O, "X.......", 1.0, {8: "X...X.X.X.X.XXXX"}).schlag(KAMPF, "X..x..X.X.x...x.", 0.92, {16: "X...X...X.X.XXXX", 24: "X...X...X.X.XXXX", 32: "X...X...XXXXXXXX", 56: "X...X...X.X.XXXX", 64: "X.X.X.X.XXXXXXXX"})
    s.spuren[-1].schlag(ST, "X.......x.......", 0.9, {47: "X...x...X...x...", 48: "X.x.X.x.XXXXXXXX"}).note(s.start(40) + 4.5, 1, s.grund, 1.0)
    s.spur("Große Trommel", "grosse_trommel", 1, -20, 0.35, locker=0.002).schlag([*O, *KAMPF, *ST], "X.......", 0.95)
    s.spur("Kleine Trommel", "kleine_trommel", 1, -25.5, 0.28).schlag(KAMPF, "..x..,x...x..,xx", 0.8).wirbel(s.start(43), s.start(49), 0.08, 0.95, 6)
    s.spur("Gong", "tamtam", 1, -23.5, 0.5)
    for t in (1, 5, 9, 25, 41, 49):
        s.spuren[-1].note(s.start(t), 4, 0, 0.85)
    s.spur("Glocken", "glocke", 1, -23, 0.6)
    for t, n in ((1, "C3"), (3, "C3"), (5, "C3"), (7, "D3"), (49, "D3"), (51, "G3"), (53, "D3"), (55, "G#3")):
        s.spuren[-1].note(s.start(t), 4, n, 0.85)
    einsaetze(s, (1, 9, 17, 25, 41, 49, 57), 3.0)

    # ---- unter der halben Kraft
    s.spur("Zweite Trompete", "trompete", 2, -20, 0.42).zweite(mel, None, 3, 0.95).zweite(chm, None, 3, 0.85)
    s.spur("Geigen Flug", "streicher", 2, -19.5, 0.38).laeufe([*H1, *H2], "C D Eb F G Ab B", 74, [[0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5, 6, 7], [7, 6, 5, 4, 5, 4, 3, 2, 3, 2, 1, 0, 1, 2, 3, 4]], 0.85)
    s.spuren[-1].begleitung(CH, "0121232101212321", 70, 0.8, 0.85).laeufe([*R1, *R2], "D E F G A Bb C#", 76, [[0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5, 6, 7], [7, 6, 5, 4, 5, 4, 3, 2, 3, 2, 1, 0, 1, 2, 3, 4]], 0.9)
    s.spuren[-1].begleitung(O, "0.1.2.1.0.1.2.1.", 72, 0.7, 0.7).begleitung(ST, "0121012101210121", 70, 0.8, 0.8)
    s.spur("Chor dazu", "chor", 2, -19.5, 0.62).akkorde([*H1, *H2, *R2], "X---X---", 63, 4, 0.9).doppel(org, 0, O, 0.9).doppel(stu, 0, ST, 0.9).zweite(chm, None, 5, 0.9)
    s.spur("Taiko rollt", "taiko", 2, -18, 0.38, mitte=0.1, locker=0.005).schlag(KAMPF, "X.xxX.xxX.xxXxxx", 0.93).schlag(O, "X...x...X...x.x.", 0.9).schlag(ST, "X...X...X...X.x.", 0.85, {48: "XxXxXxXxXXXXXXXX"})
    s.spur("Marschtrommel", "kleine_trommel", 2, -23.5, 0.3, mitte=-0.2).schlag(KAMPF, "x.xxX.xxx.xxX.xx", 0.88).schlag(ST, "o.oxo.oxo.oxo.xx", 0.8).schlag(T(33, 39), "o..,o.o.", 0.55)
    s.spur("Orgel dazu", "orgel", 2, -21.5, 0.5).akkorde([*H2, *CH, *R1, *R2], "X-------", 60, 4, 0.85)
    s.spur("Fagott Unfug", "fagott", 2, -22, 0.25).begleitung(T(33, 39), "0.2.1.20", 48, 0.85, 0.45)
    s.spur("Xylofon Unfug", "xylofon", 2, -24, 0.3).begleitung(T(33, 39), "0121 3121", 75, 0.85)
    einsaetze(s, (5, 13, 21, 29, 45, 53, 61), 2.0, 2, 0.8)

    # ---- letztes Viertel
    s.spur("Rennende Trommeln", "trommel", 3, -18.5, 0.25).schlag(KAMPF, "XxxXxxXxXxxXxxXx", 0.93).schlag(O, "XoooXoooXoooXxxx", 0.88).schlag(ST, "XoxoXoxoXoxoXxxx", 0.88).schlag(T(33, 39), "o.o.o.oo", 0.6)
    s.spur("Volles Werk", "orgel", 3, -19.5, 0.55).akkorde([*H1, *H2, *CH, *ST, *R1, *R2], "X---X---", 65, 4, 0.92).akkorde(O, "X---X---", 72, 4, 0.9)
    s.spur("Chor hoch", "chor", 3, -19, 0.65, stimmen=11).oberstimme([*O, *KAMPF, *ST], (2, 1, 1), 77, 0.95)
    s.spur("Blech tief", "posaune", 3, -19.5, 0.4, knurren=1.0, stimmen=5).doppel(mel, -24, [*H1, *H2, *R1, *R2]).doppel(chm, -12, CH).doppel(stu, -12, ST).bass(O, "1---5---", 36, 0.95)
    s.spur("Geigen oben", "streicher", 3, -20, 0.45).doppel(mel, 12, [*H1, *H2], 0.92).doppel(chm, 12, CH, 0.92).oberstimme([*R1, *R2, *O, *ST], (1, 1, 1, 1), 88, 0.9)
    s.spur("Sturmglocken", "glocke", 3, -22.5, 0.6).bass([*O, *KAMPF, *ST], "1---5---", 48, 0.9)
    s.spur("Funken", "glockenspiel", 3, -26, 0.5).begleitung([*KAMPF, *T(33, 39)], "2.3.4.3.2.3.4.5.", 76, 0.85)
    s.spur("Becken schnell", "becken", 3, -24.5, 0.28).schlag(KAMPF, "x...x...", 0.88).schlag(ST, "x.......", 0.85)
    return s


def klangland():
    """Die geheime Welt: drei alte Kinderlieder reichen sich die Hand, alles in C, damit jeder Klangstein dazu passt."""
    s = Stueck(8, "Klangland", 108, """
        C | G7 | C | C/G | C | G7 | C/G,G7 | C |
        C | C/E | F | C | F/A | C/G | G7 | C/E | G7 | C |
        C | C/E | C/G | C | F/C,C | C/E | C,G7 | C,G7 |
        F | G7""", vorlauf=0, grund="C2", hall=1.9)
    s.dynamik((1, 0.82), (8, 0.92), (9, 0.80), (18, 0.95), (19, 0.76), (26, 1.0), (28.9, 0.86))
    A, B, C, D = T(1, 8), T(9, 18), T(19, 26), T(27, 28)
    # Hänschen klein: die Okarina geht allein in die weite Welt hinein
    okarina = s.spur("Okarina", "okarina", 1, -18, 0.40, melodie=True)
    okarina.spiele(1, """G5:1! E5:1 E5:2 | F5:1! D5:1 D5:2 | C5:1 D5:1 E5:1 F5:1 | G5:1! G5:1 G5:2 |
        G5:1! E5:1 E5:2 | F5:1! D5:1 D5:2 | C5:1 E5:1 G5:1! G5:1 | C5:3! r:1""", 0.8)
    # Alle meine Entchen: auf der Spieluhr, die Zupfer watscheln hinterher
    ente = s.spur("Spieluhr", "spieluhr", 1, -18.5, 0.40, melodie=True)
    ente.spiele(9, """C5:1! D5:1 E5:1 F5:1 | G5:2! G5:2 | A5:1 A5:1 A5:1 A5:1 | G5:4! | A5:1 A5:1 A5:1 A5:1 | G5:4! |
        F5:1 F5:1 F5:1 F5:1 | E5:2! E5:2 | D5:1 D5:1 D5:1 D5:1 | C5:3! r:1""", 0.85)
    s.spur("Glöckchen", "glockenspiel", 1, -24, 0.45).doppel(ente, 12, B, 0.7)
    s.spur("Quak", "fagott", 1, -23, 0.25).spiele(10, "r:2 r:.5 G3:.5!* r:.5 G3:.5* | r:4 | r:2 r:.5 E3:.5!* r:.5 E3:.5* | r:4 | r:2 r:.5 C3:.5!* r:.5 C3:.5* | r:4 | r:2 r:.5 G3:.5!* r:.5 G3:.5* | r:4 | r:3 C3:.5!* r:.5", 0.8)
    # Bruder Jakob: als Kanon, erst das Xylofon, zwei Takte später das Fagott
    jakob = """C5:1! D5:1 E5:1 C5:1 | C5:1! D5:1 E5:1 C5:1 | E5:1! F5:1 G5:2 | E5:1! F5:1 G5:2 |
        G5:.5! A5:.5 G5:.5 F5:.5 E5:1 C5:1 | G5:.5! A5:.5 G5:.5 F5:.5 E5:1 C5:1 | C5:1 G4:1 C5:2! | C5:1 G4:1 C5:2!"""
    x = s.spur("Xylofon", "xylofon", 1, -19, 0.30, melodie=True)
    x.spiele(19, jakob, 0.9)
    s.spur("Kanon", "fagott", 1, -20, 0.28).spiele(21, "|".join(jakob.split("|")[:6]), 0.8, versatz=-24)
    s.spur("Kanon hoch", "glockenspiel", 1, -23, 0.45).spiele(23, "|".join(jakob.split("|")[:4]), 0.75, versatz=12)
    okarina.spiele(27, "A5:1.5! G5:.5 F5:1 A5:1 | G5:1! B4:1 D5:1 F5:1", 0.8)
    # Begleitung
    s.spur("Harfe", "harfe", 1, -22, 0.45).begleitung([*A, *D], "01234321", 48, 0.7).begleitung(B, "0.2.1.2.", 48, 0.7).begleitung(C, "02120212", 55, 0.55)
    s.spur("Zupfbass", "zupfbass", 1, -19.5, 0.18, locker=0.004).bass(A, "1...5...", 36, 0.8).bass(B, "1.5.1.5.", 36, 0.8).bass(C, "1...5.1.", 36, 0.8).bass(D, "1.5.1...", 36, 0.85)
    s.spur("Zupfer", "pizzicato", 1, -23, 0.30).akkorde([*A, *B, *C], "..x...x.", 64, 3, 0.75).akkorde(D, "x.x.x.xx", 64, 3, 0.8)
    s.spur("Teppich", "streicher", 1, -26, 0.5).akkorde(range(1, 29), "X-------", 60, 4, 0.55)
    s.spur("Rassel", "rassel", 1, -29, 0.2).schlag(range(1, 29), "x.o.x.oo", 0.7)
    s.spur("Trommelchen", "trommel", 1, -26, 0.25).schlag([*B, *C], "x...o.o.", 0.6, {18: "x...x.xx", 26: "x...xxxx"}).schlag(D, "x.o.x.xx", 0.7)
    # und zum Schluss, wie immer in dieser Familie:
    s.spur("Pröt", "proet", 1, -21, 0.2).note(s.start(28) + 3, 0.7, "C2", 0.9)
    return s


def klangstein():
    """Der Ton der Klangsteine (c''): Holzstab mit Glöckchen. Die anderen Töne macht das Spiel über die Geschwindigkeit."""
    n = int(1.5 * RATE)
    y = np.zeros(n)
    for x, laut in ((K.xylofon(72, 0.5, 0.9, 0), 0.9), (K.glockenspiel(72, 1.5, 0.7, 0), 0.55), (K.spieluhr(84, 1.5, 0.5, 0), 0.16)):
        x = x.mean(1)[:n]
        y[:len(x)] += x * laut
    y *= np.clip((1.5 - K.zeit(n)) / 0.4, 0, 1)
    wav("klang.wav", y / np.abs(y).max() * 0.80)


def baue_klangland(grob=False):
    lagen, zurueck = rechne(klangland(), grob)
    ogg("music_klang.ogg", lagen[0])
    schleife_eintragen("music_klang.ogg", zurueck / RATE)
    klangstein()
    return "fertig: Klangland"


STUECKE = {1: koenig_grumpel, 2: frost_grumpel, 3: sturmvogel, 4: vulkan_koenig, 5: krake_krakus, 6: schattendrache, 7: papa_kopf}


# ================================================================ Rechnen

class Bild:
    """Fertig gerechnete Töne merken: gleiche Töne klingen in drei Fassungen, das genügt gegen den Maschinen-Klang"""

    def __init__(self):
        self.fertig = {}

    def __call__(self, spur, n, dauer, staerke, i):
        staerke = float(np.clip(round(staerke * 20) / 20, 0.05, 1.0))
        extra = tuple(sorted((k, tuple(v) if isinstance(v, list) else v) for k, v in {**spur[1], **spur[2]}.items()))
        s = (spur[0], n, round(dauer, 3), staerke, i % 3, extra)
        if s not in self.fertig:
            self.fertig[s] = K.INSTRUMENTE[spur[0]](n, dauer, staerke, i % 3, **dict(extra))
        return self.fertig[s]


def rechne(s, grob=False, log=print):
    """Stück -> drei Lagen (n, 2) und die Stelle, an die die Schleife zurückspringt (Samples)"""
    schlag = 60.0 / s.tempo * RATE
    vor = round(s.vorlauf * schlag)
    lang = round(s.schlaege * schlag)
    # Rücksprung auf eine ganze Sekunde legen, damit loop_offset genau ein Sample trifft
    zurueck = int(np.ceil((vor + 3.2 * RATE) / RATE)) * RATE
    ende = vor + lang + (zurueck - vor)
    ganz = ende + RATE
    rest = 6 * RATE
    trocken = {l: np.zeros((ganz, 2), F4) for l in LAGEN}
    raum = {l: np.zeros((ganz, 2), F4) for l in LAGEN}
    bild = Bild()
    for sp in s.spuren:
        schleife, anfang = np.zeros((lang + rest, 2), F4), np.zeros((vor + rest, 2), F4)
        w = K.wuerfel(s.nr, sp.name)
        for i, (b, d, n, st, mehr) in enumerate(sorted(sp.noten, key=lambda x: (x[0], x[2]))):
            st = st * s.staerke(b) * w.uniform(0.95, 1.05)
            y = bild((sp.instrument, sp.klang, mehr), n, d * 60 / s.tempo, st, i)
            ziel, p = (anfang, vor + b * schlag) if b < 0 else (schleife, b * schlag)
            p = max(0, int(p + w.normal(0, sp.locker) * RATE * 0.8))
            y = y[:len(ziel) - p]
            ziel[p:p + len(y)] += y
        g = 10 ** ((sp.pegel - K.lautheit(schleife if any(x[0] >= 0 for x in sp.noten) else anfang)) / 20)
        for ziel, faktor in ((trocken, 1 - 0.45 * sp.hall), (raum, sp.hall)):
            z = ziel[sp.lage]
            z[:len(anfang)] += anfang * F4(g * faktor)
            z[vor:vor + len(schleife)][:ganz - vor] += (schleife * F4(g * faktor))[:ganz - vor]
            z[vor + lang:] += (schleife * F4(g * faktor))[:ganz - vor - lang]
        bild.fertig.clear()
    fahne = K.hallfahne(s.hall)

    def summe_regler(f):
        # Grummeln unter 30 Hz weg, etwas weniger Mulm, etwas mehr Glanz
        return (1 - K.tief(np.maximum(f, 1e-3), 30, 4)) * (1 - 0.22 * K.berg(f, 240, 260)) * (1 + 0.55 * f ** 2 / (f ** 2 + 2600 ** 2)) * K.tief(f, 15500, 8)

    lagen = []
    for l in LAGEN:
        x = trocken[l] + (0 if grob else K.falten(raum[l], fahne) * F4(1.15))
        x = K.klangregler(x, summe_regler)
        # ganz tiefe Töne in die Mitte
        seite = K.klangregler((x[:, :1] - x[:, 1:]) * F4(0.5), lambda f: 1 - K.tief(np.maximum(f, 1e-3), 120, 3))
        mitte = (x[:, :1] + x[:, 1:]) * F4(0.5)
        lagen.append(np.concatenate([mitte + seite, mitte - seite], axis=1))
    return abmischen(lagen, zurueck, ende, log, s.name)


def abmischen(lagen, zurueck, ende, log, name):
    """Lagen so stellen, dass die drei Phasen genau die Ziel-Lautheit haben, dann gemeinsam begrenzen"""
    teil = slice(zurueck, ende)
    summe = np.zeros_like(lagen[0])
    regler = []
    for i, x in enumerate(lagen):
        if i == 0:
            g = 10 ** ((ZIEL_LAUT[0] - K.lautheit(x[teil])) / 20)
        else:
            u, o = 0.05, 6.0
            for _ in range(12):
                g = (u * o) ** 0.5
                if K.lautheit(summe[teil] + x[teil] * F4(g)) < ZIEL_LAUT[i]:
                    u = g
                else:
                    o = g
        regler.append(20 * np.log10(g))
        lagen[i] = x * F4(g)
        summe = summe + lagen[i]
    kurve = K.begrenzer(summe, DECKE)
    lagen = [(x * kurve[:, None])[:ende] for x in lagen]
    weg = -20 * np.log10(kurve[teil])
    log(f"{name}: {ende / RATE:.1f} s, Schleife ab {zurueck / RATE:.0f} s ({(ende - zurueck) / RATE:.1f} s), Lagen {', '.join(f'{r:+.1f}' for r in regler)} dB, "
        f"Begrenzer im Mittel {weg.mean():.2f} dB, höchstens {weg.max():.1f} dB")
    return lagen, zurueck


# ---------------------------------------------------------------- Dateien

def ogg(name, x, guete=4.5):
    subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", "-y", "-v", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", str(guete), str(ZIEL / name)], input=x.astype("<f4").tobytes(), check=True)


def wav(name, x):
    with wave.open(str(ZIEL / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def schleife_eintragen(name, sekunden):
    """loop und loop_offset in die .import-Datei schreiben (Godot behält sie beim nächsten Import)"""
    p = ZIEL / (name + ".import")
    if not p.exists():
        p.write_text('[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[deps]\n\nsource_file="res://sounds/%s"\n\n[params]\n\nloop=false\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n' % name, encoding="utf-8", newline="\n")
    t = p.read_text(encoding="utf-8")
    t = re.sub(r"(?m)^loop=.*$", "loop=true", t)
    t = re.sub(r"(?m)^loop_offset=.*$", f"loop_offset={sekunden:.1f}", t)
    p.write_text(t, encoding="utf-8", newline="\n")


def baue(nr, grob=False):
    lagen, zurueck = rechne(STUECKE[nr](), grob)
    for l, x in zip(LAGEN, lagen):
        ogg(f"music_boss{nr}_{l}.ogg", x)
        schleife_eintragen(f"music_boss{nr}_{l}.ogg", zurueck / RATE)
    return nr


# ================================================================ Fanfaren, Herzklopfen, Gebrüll

def fanfare(nr):
    """Gewonnen! In der Dur-Tonart des Endgegners: erste Stufe, dann die Heldenkadenz (tiefe Sechs, tiefe Sieben, Eins)."""
    finale = nr == 7
    um = {1: 7, 2: 4, 3: 3, 4: 2, 5: 5, 6: 6, 7: 0}[nr]      # G, E, Es, D, F, Fis, C
    dur = lambda stufe, art="": [k for k, v in {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}.items() if v == (um + stufe) % 12][0] + art
    if finale:
        akk = f"{dur(0)} | {dur(5)} | {dur(2, 'm')},{dur(7)} | {dur(8)},{dur(10)} | {dur(0)} | {dur(0)}"
        text = """G4:.5! E4:1! C4:.5 D4:.5 E4:.5 G4:1! | A4:.5! F4:1! C4:.5 F4:.5 A4:.5 C5:1! | A4:.75! F4:.25 D4:1 G4:.75! B4:.25 D5:1! |
            C5:1! Eb5:1 D5:1! F5:1 | G5:.5! E5:1! C5:.5 G5:2! | G5:4!"""
    else:
        akk = f"{dur(0)} | {dur(8)},{dur(10)} | {dur(0)} | {dur(0)}"
        text = "G4:.33! G4:.33 G4:.34 C5:1! G4:.5 C5:.5 E5:1! | Eb5:1! C5:1 D5:1! F5:1 | G5:4! | r:4"
    s = Stueck(nr, f"Fanfare {nr}", 144 if finale else 150, akk, vorlauf=0, grund="C2", hall=2.6)
    n = s.takte
    voll = T(1, n - 1)
    m = s.spur("Trompeten", "trompete", 1, -16, 0.4, melodie=True, stimmen=4)
    m.spiele(1, text, 0.95, versatz=um if um < 6 else um - 12)
    s.spur("Zweite", "trompete", 1, -19, 0.4).zweite(m, None, 3)
    s.spur("Hörner", "horn", 1, -19, 0.45, stimmen=5).doppel(m, -12)
    s.spur("Posaunen", "posaune", 1, -20, 0.4).akkorde(T(1, n - 2), "X-x-X-x-", 54, 4, 0.9, 0.8).akkorde([n - 1], "X-------", 55, 4, 0.95)
    s.spur("Tuba", "tuba", 1, -19, 0.3).bass(T(1, n - 2), "1-5-1-5-", 31, 0.95).bass([n - 1], "1-------", 31, 1.0)
    s.spur("Geigen", "streicher", 1, -21, 0.45).begleitung(T(1, n - 2), "0123 4321 2345 6543", 67, 0.85, 0.85).akkorde([n - 1], "X-------", 76, 4, 0.9)
    s.spur("Glockenspiel", "glockenspiel", 1, -24, 0.5).doppel(m, 12, None, 0.9).begleitung([n - 1], "0123456789......", 76, 0.8)
    s.spur("Kleine Trommel", "kleine_trommel", 1, -23, 0.3).schlag(T(1, n - 2), "X.xxX.xxX.xxXxxx", 0.9).wirbel(s.start(n - 1), s.start(n - 1) + 3, 0.7, 0.35, 7)
    s.spur("Taiko", "taiko", 1, -18, 0.4).schlag(T(1, n - 2), "X...x.x.X...x.x.", 0.95).schlag([n - 1], "X...........", 1.0)
    pk = s.spur("Pauken", "pauke", 1, -19, 0.4).bass(T(1, n - 2), "1.5.1.5.", 38, 0.9)
    pk.wirbel(s.start(n - 1), s.start(n - 1) + 3, 0.9, 0.4, 6, 38 + (um - 38) % 12)
    b = s.spur("Becken", "becken", 1, -22, 0.35).note(0, 1, 0, 0.9).note(s.start(n - 1), 1, 0, 1.0)
    if finale:
        s.spur("Chor", "chor", 1, -18, 0.6, stimmen=12).akkorde(T(1, n - 2), "X---X---", 64, 4, 0.95).akkorde([n - 1], "X-------", 67, 4, 1.0)
        s.spur("Orgel", "orgel", 1, -20, 0.55).akkorde(voll, "X-------", 64, 4, 0.9)
        s.spur("Glocken", "glocke", 1, -21, 0.6).bass(voll, "1-5-1-5-", 48, 0.9)
        s.spur("Kuckuck", "okarina", 1, -22, 0.5).note(s.start(n) - 1.2, 0.4, "G5", 0.9).note(s.start(n) - 0.7, 0.8, "E5", 0.85)
        b.note(s.start(3), 1, 0, 0.8).note(s.start(5), 1, 0, 1.0)
    schlag = 60 / s.tempo * RATE
    laenge = int(s.schlaege * schlag)
    alles, raum = np.zeros((laenge, 2), F4), np.zeros((laenge, 2), F4)
    bild = Bild()
    for sp in s.spuren:
        spur = np.zeros((laenge, 2), F4)
        for i, (bb, d, nn, st, mehr) in enumerate(sp.noten):
            y = bild((sp.instrument, sp.klang, mehr), nn, d * 60 / s.tempo, st, i)
            p = int(bb * schlag)
            y = y[:laenge - p]
            spur[p:p + len(y)] += y
        g = 10 ** ((sp.pegel - K.lautheit(spur)) / 20)
        alles += spur * F4(g * (1 - 0.45 * sp.hall))
        raum += spur * F4(g * sp.hall)
    x = alles + K.falten(raum, K.hallfahne(s.hall)) * F4(1.15)
    x = K.klangregler(x, lambda f: (1 - K.tief(np.maximum(f, 1e-3), 35, 4)) * (1 - 0.22 * K.berg(f, 240, 260)) * (1 + 0.5 * f ** 2 / (f ** 2 + 2600 ** 2)))
    x *= F4(10 ** ((-11.0 - K.lautheit(x)) / 20))
    x *= K.begrenzer(x, DECKE)[:, None]
    aus = int(1.2 * RATE)
    x[-aus:] *= np.linspace(1, 0, aus)[:, None].astype(F4) ** 2
    ogg(f"music_sieg{nr}.ogg", x)
    return f"Fanfare {nr}: {laenge / RATE:.1f} s, {K.lautheit(x):.1f} LUFS"


def herzklopfen():
    """Kurz vor der Arena: tiefes Grummeln und ein Herz. Die Schleife ist ein Kreis, alles läuft am Ende vorne wieder hinein."""
    takt, schlaege = 0.92, 8
    n = round(takt * schlaege * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    f[0] = 1e-3
    t = K.zeit(n)
    x = np.zeros((n, 2))

    def dazu(y, sek, laut):
        p = int(sek * RATE)
        i = (p + np.arange(len(y))) % n
        np.add.at(x, i, y * laut)
    for seite in (0, 1):
        w = K.wuerfel("grummeln", seite)
        roh = np.fft.rfft(w.normal(size=n))
        for u, o, laut, tempo in ((38, 95, 0.16, 1), (95, 240, 0.07, 2), (240, 700, 0.018, 3)):
            y = np.fft.irfft(roh * K.tief(f, o, 5) * (1 - K.tief(f, u, 5)), n)
            x[:, seite] += y / y.std() * laut * (0.75 + 0.25 * np.sin(2 * np.pi * tempo * t * RATE / n + seite))
    for i in range(schlaege):
        for spaet, laut, ton_ in ((0.0, 1.0, 36), (0.27, 0.68, 34)):
            dazu(K.grosse_trommel(ton_, 1, 0.95, i), i * takt + spaet, 0.75 * laut)
            dazu(K.pauke(ton_, 1, 0.7, i, mitte=0.0, daempfen=0.35), i * takt + spaet, 0.34 * laut)
    # ganz leise ein Reiben in den Geigen und ein ferner Gong
    for ton_, wo in ((71, 0.0), (72, 1.8), (77, 3.6), (72, 5.4)):
        dazu(K.zittern(ton_, 2.4, 0.6, 0, an=1.0, ab=0.9), wo, 0.035)
    dazu(K.tamtam(36, 1, 0.7, 0), 0.0, 0.16)
    x *= 10 ** ((-17.0 - K.lautheit(np.concatenate([x, x]).astype(F4))) / 20)
    # Hall als Kreis
    h = np.zeros((n, 2))
    fahne = K.hallfahne(3.0)
    np.add.at(h, np.arange(len(fahne)) % n, fahne)
    x = x * 0.8 + 0.30 * np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(h, axis=0), n, axis=0)
    x = np.tanh(x * 1.1) / 1.1
    ogg("music_vorboss.ogg", x.astype(F4))
    schleife_eintragen("music_vorboss.ogg", 0.0)
    return f"Herzklopfen: {n / RATE:.2f} s, Spitze {np.abs(x).max():.2f}"


# Gebrüll je Endgegner: Dauer, Tonhöhe über die Zeit, Mundöffnungen (Hz), Rauheit, Luft, Flattern (Hz), Mund auf/zu über die Zeit
BRUELL = {
    1: (1.5, [92, 120, 112, 84, 66], (430, 900, 2300), 0.55, 0.20, 19, [0.2, 1, 0.8, 0.5, 0.2]),      # brummig und beleidigt
    2: (1.6, [120, 150, 138, 104, 88], (520, 1300, 2900), 0.45, 0.42, 24, [0.3, 1, 0.7, 0.8, 0.2]),    # klirrend kalt
    3: (1.4, [320, 620, 780, 640, 380], (1100, 2300, 3300), 0.40, 0.30, 31, [0.3, 1, 1, 0.8, 0.3]),    # Kreischen
    4: (1.9, [70, 98, 88, 72, 50], (380, 760, 2100), 0.75, 0.35, 15, [0.1, 1, 0.9, 0.6, 0.2]),         # Grollen
    5: (1.8, [58, 76, 62, 84, 48], (260, 620, 1500), 0.55, 0.15, 7, [0.1, 0.8, 0.3, 0.9, 0.1]),        # blubbert
    6: (2.4, [64, 104, 118, 92, 46], (460, 980, 2500), 0.85, 0.45, 17, [0.1, 0.9, 1, 0.8, 0.2]),       # der Große
}


def gebruell(nr):
    dauer, hoehe, mund, rau, luft, flattern, auf = BRUELL[nr]
    w = K.wuerfel("bruell", nr)
    n = int(dauer * RATE)
    t = K.zeit(n)
    x = t / dauer
    f0 = np.interp(x, np.linspace(0, 1, len(hoehe)), hoehe)
    offen = np.interp(x, np.linspace(0, 1, len(auf)), auf)
    y = np.zeros(n)
    # drei Kehlen übereinander, jede zittert anders; die tiefste schwingt halb so schnell
    for teil, laut in ((1.0, 1.0), (0.5, 0.75), (1.012, 0.7)):
        c = 1 + rau * 0.10 * K.wandern(n, w, flattern * 1.7, 1.0) + 0.05 * rau * np.sin(2 * np.pi * flattern * t)
        p = np.cumsum(f0 * teil * c) / RATE
        u = p - np.floor(p)
        # Kehlschlag: schnell zu, langsam auf
        y += laut * ((np.exp(-u * 5.0) - 0.2) + 0.25 * np.sin(4 * np.pi * u) * np.exp(-u * 3)) * (1 - rau * 0.6 * np.clip(K.wandern(n, w, flattern * 2, 0.6), 0, 1))
    y += w.normal(size=n) * luft * (0.5 + 0.5 * np.exp(-((p - np.floor(p)) * 4)))
    # Mund: das Öffnen verschiebt die Resonanzen, gerechnet als Überblendung von zu nach auf
    def durch(faktor, hell):
        return K.klangregler(y[:, None].astype(F4), lambda f: (0.10 + sum(g * K.berg(f, m * faktor, m * 0.38) for m, g in zip(mund, (1.0, 0.8, 0.35)))) * K.tief(f, hell, 3) * (1 - K.tief(np.maximum(f, 1e-3), 55, 4)))[:, 0]
    y = durch(0.72, 1500) * (1 - offen) + durch(1.08, 5200) * offen
    h = np.clip(t / 0.09, 0, 1) ** 1.5 * np.clip((dauer - t) / 0.35, 0, 1) ** 1.3 * (0.55 + 0.45 * offen) * (1 - 0.35 * rau * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(flattern * (1 + 0.3 * K.wandern(n, w, 6, 1))) / RATE)))
    y = y / np.sqrt((y ** 2).mean()) * h
    if nr == 5:
        # Luftblasen
        for k in range(16):
            a = w.uniform(0.1, dauer - 0.25)
            m = int(0.09 * RATE)
            tt = K.zeit(m)
            fb = w.uniform(280, 620)
            i = int(a * RATE)
            y[i:i + m] += np.sin(2 * np.pi * (fb * tt + fb * 3.2 * tt ** 2)) * np.sin(np.pi * tt / 0.09) * 0.9
    y = np.tanh(y * 0.8)
    y = np.concatenate([y, np.zeros(int(0.7 * RATE))]).astype(F4)
    y = y * F4(0.8) + K.falten(np.stack([y, y], 1), K.hallfahne(1.1))[:, 0] * F4(0.45)
    y[-4000:] *= np.linspace(1, 0, 4000)
    wav(f"boss_bruell{nr}.wav", y / np.abs(y).max() * 0.88)
    return f"Gebrüll {nr}: {len(y) / RATE:.1f} s"


def schlaege():
    """boss_stampf = schwere Landung, boss_wende = der Gegner wird wütend (ohne Tonhöhe, passt also zu jedem Akkord)"""
    n = int(1.1 * RATE)
    t = K.zeit(n)
    w = K.wuerfel("stampf")
    y = np.zeros(n)
    y += K.grosse_trommel(33, 1, 1.0, 0).mean(1)[:n]
    y += K.taiko(36, 1, 1.0, 1).mean(1)[:n] * 0.8
    y += K.rausch(n, 60, 420, w) * np.exp(-t / 0.10) * 0.75
    y += K.rausch(n, 500, 3200, w) * np.exp(-t / 0.035) * 0.45
    for _ in range(14):
        # Steinchen rieseln nach
        i = int(w.uniform(0.10, 0.55) * RATE)
        m = int(0.03 * RATE)
        y[i:i + m] += K.rausch(m, 700, 3500, w) * np.exp(-K.zeit(m) / 0.007) * w.uniform(0.06, 0.18)
    y = np.tanh(y * 1.3) * np.clip((1.1 - t) / 0.3, 0, 1)
    wav("boss_stampf.wav", y / np.abs(y).max() * 0.92)

    n = int(3.0 * RATE)
    y = np.zeros(n)
    for k, (wo, laut) in enumerate(((0.0, 0.75), (0.13, 0.85), (0.26, 1.0))):
        z = K.taiko(34, 1, laut, k).mean(1)
        i = int(wo * RATE)
        y[i:i + len(z)] += z[:n - i]
    i = int(0.26 * RATE)
    for z, laut in ((K.becken(0, 1, 1.0, 1), 0.75), (K.tamtam(0, 1, 1.0, 1), 0.8), (K.grosse_trommel(33, 1, 1.0, 1), 0.9)):
        z = z.mean(1)[:n - i]
        y[i:i + len(z)] += z * laut
    y = np.tanh(y) * np.clip((3.0 - K.zeit(n)) / 1.2, 0, 1)
    wav("boss_wende.wav", y / np.abs(y).max() * 0.88)
    return "Stampfer und Wende"


def aufgabe(a):
    art, nr, grob = a
    if art == "klangland":
        return baue_klangland(grob)
    if art == "stueck":
        return f"fertig: Stück {baue(nr, grob)}"
    return {"fanfare": lambda: fanfare(nr), "herz": herzklopfen, "bruell": lambda: gebruell(nr), "schlaege": schlaege}[art]()


def main():
    worte = [a for a in sys.argv[1:] if not a.startswith("-")]
    grob = "--grob" in sys.argv
    nummern = [int(a) for a in worte if a.isdigit()] or ([] if worte else list(STUECKE))
    liste = [("stueck", n, grob) for n in sorted(nummern, key=lambda n: -n)]
    if not worte or "klangland" in worte:
        liste.append(("klangland", 0, grob))
    if not worte or "klang" in worte:
        liste += [("fanfare", n, grob) for n in STUECKE] + [("bruell", n, grob) for n in BRUELL] + [("herz", 0, grob), ("schlaege", 0, grob)]
    with ProcessPoolExecutor(min(7, len(liste))) as p:
        for z in p.map(aufgabe, liste):
            print(z, flush=True)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
