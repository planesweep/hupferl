#!/bin/bash
# Rechnet die Bilder für Vulkan, Drachenwelt und Finale neu: shaders/hintergrund/werkzeug/backen_feuer.sh [Namensanfang,Namensanfang ...]
# Braucht die Grafikkarte (kein --headless). GODOT = Pfad zur Godot-4.4.1-Konsolenversion.
set -e
cd "$(dirname "$0")/../../.."
: "${GODOT:?Bitte GODOT auf die Godot-Konsolenversion setzen}"
nur="${1:-}"
"$GODOT" --path . --audio-driver Dummy --resolution 320x180 --position 12000,0 \
	res://shaders/hintergrund/werkzeug/erzeuger.tscn -- --nur="$nur" --auftraege=res://shaders/hintergrund/werkzeug/auftraege_feuer.gd --daten=res://art/hintergrund/daten_feuer.tres 2>&1 \
	| grep -E "\[erzeuger\]|ERROR|WARNING|SCRIPT|SHADER|at:|error" || true
# neue Bilder importieren (setzt Mipmaps laut .import)
"$GODOT" --headless --path . --import 2>&1 | grep -E "ERROR|WARNING" | grep -v "resources still in use" || true
