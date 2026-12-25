"""Papas Stimme ins Spiel holen.

Eine Handy-Aufnahme mit allen zwölf Sätzen hintereinander, dazwischen je etwa zwei Sekunden Pause:

    python tools/papa_stimme.py aufnahme.m4a

Das Werkzeug schneidet an den Pausen, macht alles gleich laut und legt die Stücke unter sounds/papa/ ab.
Einzelne Sätze (auch als zweite Fassung, dann wechselt das Spiel zufällig ab):

    python tools/papa_stimme.py neu.m4a autsch
    python tools/papa_stimme.py neu.m4a autsch2

Die Stimme wird tief wie bei einem Riesen, mit etwas Hall. Mit "--natur" am Ende bleibt sie, wie sie ist.

Braucht ffmpeg. Danach das Projekt einmal in Godot öffnen (oder godot --headless --import).
"""
import pathlib
import re
import subprocess
import sys

SAETZE = [
    ("kuckuck", "Kuckuck!"),
    ("huhu", "Huhu, hier oben!"),
    ("hihi", "Hihihi, das kitzelt!"),
    ("autsch", "Aua, mein Kopf!"),
    ("start", "Na wartet, jetzt kommt der Papa!"),
    ("feuer", "Achtung, heiß!"),
    ("augen", "Schau mir in die Augen!"),
    ("plumps", "Achtung, ich kooomme!"),
    ("schwindel", "Oje, ist mir schwindelig ..."),
    ("sauer", "Jetzt werd ich aber grantig!"),
    ("lachen", "Muhahaha!"),
    ("verloren", "Na gut, ihr habt gewonnen! Und jetzt ab ins Bett!"),
]
# Stimme doppelt: einmal tiefer, einmal eine halbe Etage darunter und leise dazu, dann ein kurzer Raumhall
RIESE = ("aresample=44100,asplit=2[a][b];"
         "[a]asetrate=44100*0.80,aresample=44100,atempo=1.12[h];"
         "[b]asetrate=44100*0.56,aresample=44100,atempo=1.6,lowpass=f=900,volume=0.55[t];"
         "[h][t]amix=inputs=2:duration=longest:normalize=0,bass=g=4:f=130,"
         "aecho=0.85:0.75:38|83|141:0.26|0.17|0.10,")
ZIEL = pathlib.Path(__file__).resolve().parent.parent / "sounds" / "papa"


def ffmpeg(*teile):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", "-y", *map(str, teile)],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode != 0:
        sys.exit("ffmpeg-Fehler:\n" + r.stderr[-1500:])
    return r.stderr


def stuecke(datei, pause):
    """Zeiten (Anfang, Ende) aller gesprochenen Stellen, leiser als der Durchschnitt gilt als Pause."""
    pegel = float(re.search(r"mean_volume: (-?[\d.]+) dB", ffmpeg("-i", datei, "-af", "volumedetect", "-f", "null", "-")).group(1))
    log = ffmpeg("-i", datei, "-af", f"highpass=f=80,silencedetect=noise={pegel - 9:.1f}dB:d=0.25", "-f", "null", "-")
    dauer = re.search(r"Duration: (\d+):(\d+):([\d.]+)", log)
    ende = int(dauer[1]) * 3600 + int(dauer[2]) * 60 + float(dauer[3])
    still = [(float(a), float(b)) for a, b in zip(re.findall(r"silence_start: (-?[\d.]+)", log),
                                                   re.findall(r"silence_end: ([\d.]+)", log) + [str(ende)])]
    laut, t = [], 0.0
    for a, b in still + [(ende, ende)]:
        if a - t > 0.12:
            laut.append([t, a])
        t = b
    # kurze Atempausen gehören zum selben Satz
    saetze = []
    for a, b in laut:
        if saetze and a - saetze[-1][1] < pause:
            saetze[-1][1] = b
        else:
            saetze.append([a, b])
    return [(max(0.0, a - 0.06), min(ende, b + 0.12)) for a, b in saetze]


def schneide(datei, von, bis, name):
    natur = "--natur" in sys.argv
    ZIEL.mkdir(parents=True, exist_ok=True)
    lang = bis - von
    ffmpeg("-ss", f"{von:.3f}", "-t", f"{lang:.3f}", "-i", datei, "-vn", "-ac", 1, "-ar", 44100,
           "-filter_complex", "highpass=f=80,afade=t=in:d=0.02,"
           f"afade=t=out:st={max(0.0, lang - 0.06):.3f}:d=0.06," + ("" if natur else RIESE)
           + "acompressor=threshold=-26dB:ratio=5:attack=4:release=90:makeup=8dB,alimiter=limit=0.8,loudnorm=I=-15:TP=-1.5:LRA=5",
           "-c:a", "libvorbis", "-q:a", 5, ZIEL / f"{name}.ogg")


def main():
    sys.argv[1:] = [a for a in sys.argv[1:] if a != "--natur"] + [a for a in sys.argv[1:] if a == "--natur"]
    if len(sys.argv) < 2:
        sys.exit(__doc__ + "\nReihenfolge der Sätze:\n" + "\n".join(f"  {i + 1:2}. {t}" for i, (_, t) in enumerate(SAETZE)))
    datei = pathlib.Path(sys.argv[1])
    if not datei.exists():
        sys.exit(f"Datei nicht gefunden: {datei}")
    if len(sys.argv) > 2 and sys.argv[2] != "--natur":
        name = sys.argv[2]
        if name.rstrip("2345") not in [n for n, _ in SAETZE]:
            sys.exit("Unbekannter Name. Möglich: " + ", ".join(n for n, _ in SAETZE))
        t = stuecke(datei, 0.9)
        schneide(datei, t[0][0], t[-1][1], name)
        print(f"{name}.ogg fertig")
        return
    # Pausenlänge so wählen, dass genau so viele Stücke herauskommen wie Sätze
    for pause in (1.2, 1.0, 0.8, 1.5, 0.6, 1.8):
        t = stuecke(datei, pause)
        if len(t) == len(SAETZE):
            break
    else:
        t = stuecke(datei, 1.0)
        zeiten = "\n".join(f"  {a:6.1f} bis {b:6.1f} s" for a, b in t)
        sys.exit(f"{len(t)} Stücke gefunden, erwartet sind {len(SAETZE)}. Nichts geändert. Gefunden:\n{zeiten}")
    for (a, b), (name, text) in zip(t, SAETZE):
        schneide(datei, a, b, name)
        print(f"{name}.ogg  {b - a:4.1f} s  {text}")


main()
