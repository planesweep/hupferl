"""Baut das Programmsymbol (icon.png) aus Leo und dem Stern. Braucht Pillow: python tools/symbol.py"""
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

W = Path(__file__).resolve().parent.parent
N = 1024
SPALTEN, BILDER, BILD = 10, 180, 95          # Aufbau von leo.png, Bild 95 = Winken

leo = Image.open(W / "art/figuren/leo.png").convert("RGBA")
zeilen = math.ceil(BILDER / SPALTEN)
b, h = leo.width // SPALTEN, leo.height // zeilen
x, y = BILD % SPALTEN * b, BILD // SPALTEN * h
figur = leo.crop((x, y, x + b, y + h))
# das Halstuch ist im Bild grau und wird erst im Spiel gefärbt
tuch = Image.open(W / "art/figuren/leo_tuch.png").convert("L").resize(leo.size).crop((x, y, x + b, y + h))
rot = ImageChops.multiply(figur.convert("RGB"), Image.new("RGB", figur.size, (240, 60, 50)))
figur = Image.merge("RGBA", (*Image.composite(rot, figur.convert("RGB"), tuch).split(), figur.getchannel("A")))
figur = figur.crop(figur.getbbox())
stern = Image.open(W / "art/figuren/zubehoer_stern.png").convert("RGBA")

# Himmel mit Strahlen
grund = Image.new("RGBA", (N, N))
z = ImageDraw.Draw(grund)
for i in range(N):
    t = i / N
    z.line([(0, i), (N, i)], fill=(int(70 + 90 * t), int(120 + 100 * t), int(235 + 15 * t), 255))
strahlen = Image.new("RGBA", (N, N))
z = ImageDraw.Draw(strahlen)
for k in range(12):
    a = k * math.tau / 12
    z.polygon([(N / 2, N * 0.55)] + [(N / 2 + math.cos(a + d) * 1200, N * 0.55 + math.sin(a + d) * 1200) for d in (-0.13, 0.13)], fill=(255, 255, 255, 60))
grund = Image.alpha_composite(grund, strahlen)


def lege(teil, breite, mitte, dreh=0):
    global grund
    t = teil.resize((breite, breite * teil.height // teil.width), Image.LANCZOS).rotate(dreh, expand=True, resample=Image.BICUBIC)
    ort = (int(mitte[0] - t.width / 2), int(mitte[1] - t.height / 2))
    s = Image.new("RGBA", (N, N))
    s.paste((40, 20, 90, 120), (ort[0], ort[1] + 18), t.getchannel("A"))
    e = Image.new("RGBA", (N, N))
    e.paste(t, ort, t)
    grund = Image.alpha_composite(Image.alpha_composite(grund, s.filter(ImageFilter.GaussianBlur(16))), e)


breite = int(N * 0.90)
lege(figur, breite, (N * 0.49, N * 0.09 + breite * figur.height / figur.width / 2))
lege(stern, 330, (N * 0.81, N * 0.79), -12)

maske = Image.new("L", (N, N), 0)
ImageDraw.Draw(maske).rounded_rectangle((16, 16, N - 16, N - 16), 210, fill=255)
fertig = Image.new("RGBA", (N, N))
fertig.paste(grund, (0, 0), maske)
ImageDraw.Draw(fertig).rounded_rectangle((16, 16, N - 16, N - 16), 210, outline=(255, 210, 59, 255), width=34)
fertig.resize((512, 512), Image.LANCZOS).save(W / "icon.png")
print("icon.png fertig")
