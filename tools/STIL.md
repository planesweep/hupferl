# Grafik-Stil: weiche Plüschwelt

Vertrag für alle, die an der Grafik arbeiten. Ziel ist ein moderner Konsolen-Plattformer, in dem alles
aussieht wie aus Plüsch, Knete, Filz und lackiertem Holz gebaut. Zielgerät ist ein PC am
Fernseher mit einer Auflösung zwischen 2K und 4K.

## Feste Regeln für das Bild

| Achse | Regel |
|---|---|
| Form | Rund, dick, weich. Keine spitzen Dreiecke außer bei Gefahr (Stacheln, Zähne, Eis). |
| Licht | Hauptlicht von **oben, leicht von links vorne**, warm. Schattenseite unten, kühl-violett statt grau. |
| Rand | **Keine schwarzen Umrisslinien.** Formen trennen sich durch Licht, Schatten und hellen Randschein. |
| Volumen | Jede Fläche hat mindestens einen Verlauf, Kontaktschatten und eine helle Oberkante. Keine einfarbigen Flächen. |
| Material | Muss erkennbar sein: Fell, Stoff, Erde, Holz, Eis, Stein, Zuckerguss, Glas. Feine Struktur statt Glätte. |
| Detail | Am meisten Detail bei Figuren, weniger am Boden, am wenigsten im Hintergrund. |
| Helligkeit | Spielebene kräftig und kontrastreich. Hintergrund blasser, weicher und nach hinten im Dunst. |
| Farbe | Die Farbwelt je Thema (scripts/themes.gd) bleibt erkennbar. Gefahr = warm leuchtend, Belohnung = Gold. |
| Bewegung | Alles lebt ein wenig: Wind, Atmen, Glitzern. Langsam und klein, nie ablenkend. |

Lesbarkeit geht vor Schönheit: Spieler, Gegner, Münzen und Gruben müssen vom Sofa aus sofort erkennbar sein,
auch mit 4 Spielern und herausgezoomter Kamera.

## Was sich nicht ändern darf

- Levels (`levels/*.txt`), Kollisionen, Größen, Geschwindigkeiten, Spielregeln, Tasten, Texte, Töne
- Kachelgröße 48 und die Position von allem, worauf man stehen kann: Die sichtbare Oberkante bleibt die Trittkante
- "Es wird immer düsterer" (`mood` 0 bis 1) bleibt erhalten, aber farbig statt grau

## Technik

- Godot **4.4.1**, PC mit **Forward+**, Fire TV mit **Compatibility**. Shader müssen in beiden übersetzen.
- Dichte: Texturen mit 3 bis 4 Bildpixeln je Spielpixel (2K braucht 2,2, volles 4K 3,3),
  mit Mipmaps und `texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`.
- Kanten glätten: im Shader über `fwidth`/`smoothstep` oder in der Textur. **MSAA ist aus** (kostet in 4K 7 ms),
  blanke `draw_colored_polygon`/`draw_circle`-Kanten sehen also treppig aus und sollen verschwinden.
- Zeichnen in `_draw()` nur neu, wenn sich etwas ändert. Bewegung gehört in Shader (`TIME`).
- Budget auf dem PC (RX 6700 XT) in 2560x1440: ganzes Bild höchstens 6 ms GPU, davon Hintergrund und
  Vordergrund höchstens 2,5 ms und Spielwelt höchstens 1,5 ms. Durchgehend 60 fps mit 4 Spielern.
- Leuchten: Farbwerte über 1.0 (z. B. `Color(2.0, 0.9, 0.3)`) glühen, wenn HDR 2D aktiv ist. Sparsam einsetzen.
- Nur selbst Erzeugtes: Code, Shader, vom eigenen Werkzeug berechnete Bilder. Keine Downloads, keine fremden Bilder.
- Kommentare und Namen auf Deutsch wie im restlichen Projekt.

## Wem gehört was

| Bereich | Dateien |
|---|---|
| hintergrund | `scripts/background.gd`, `scripts/foreground.gd`, neue Dateien unter `shaders/hintergrund/`, `art/hintergrund/`; in `themes.gd` nur sky, hill, sun, cloud, dark |
| welt | `scripts/terrain_chunk.gd`, `block.gd`, `coin.gd`, `item.gd`, `spring.gd`, `flag.gd`, `mover.gd`, `lava.gd`, `currents.gd`, `wonder_star.gd`, neue Dateien unter `shaders/welt/`, `art/welt/`; in `themes.gd` nur dirt, edge, top, plank, bush |
| gegner | `scripts/enemy.gd`, `boss_projectile.gd`, `fireball.gd`, `shot.gd`, `fire_storm.gd`, `art/gegner/`, `tools/studio/gegner_*` |
| figuren | alles andere, auch `project.godot`, `main.gd`, `fx.gd`, `hud.gd`, `map.gd`, Spieler, Endgegner, `tools/` |

Wer etwas in einer fremden Datei braucht, schreibt es in `STATUS.md` und ändert es nicht selbst.

## Prüfen

```bash
tools/shot.sh 1 4,10 /pfad/bild     # Level 1 nach 4 und 10 Sekunden, 2560x1440 (GROESSE=3840x2160 für 4K)
```

Levelnummern in Kartenreihenfolge: 1-4 Wiese, 5-8 Schnee, 9-12 Wasser, 13-16 Wolken, 17-19 Vulkan,
20-23 Drache, 24 Finale. Jedes Bild wirklich ansehen, mit dem alten Stand vergleichen und nachbessern.
