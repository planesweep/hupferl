#!/bin/bash
# Bilder aus dem laufenden Spiel: tools/shot.sh <Level> <Sekunden,Sekunden> <Zielpfad ohne Endung> [weitere Argumente]
# Das Fenster liegt außerhalb des Bildschirms, der Spielstand in einem eigenen Ordner.
# GRENZENLOS=1 misst ohne Bildbegrenzung (volle Leistung der Grafikkarte).
# METHODE=gl_compatibility prüft die Darstellung für Fire TV.
# GODOT = Pfad zu Godot 4.4.1 (Konsolen-Version), TESTDATEN = Ordner für Spielstände beim Testen.
set -e
cd "$(dirname "$0")/.."
: "${GODOT:?Bitte GODOT auf die Godot-Konsolenversion setzen}"
: "${TESTDATEN:=$PWD/.godot/testdaten}"
mkdir -p "$TESTDATEN"
export APPDATA="$(cygpath -w "$TESTDATEN")"
export GROESSE="${GROESSE:-2560x1440}"
level="$1"; at="$2"; out="$(cygpath -m "$3")"; shift 3
[ -d .godot/imported ] || "$GODOT" --headless --path . --import >/dev/null 2>&1
timeout 120 "$GODOT" --path . --rendering-method "${METHODE:-forward_plus}" --audio-driver Dummy ${GRENZENLOS:+--disable-vsync} --borderless --resolution "$GROESSE" --position 12000,0 \
	res://tools/shot.tscn -- --level="$level" --at="$at" --shot="$out" "$@" 2>&1 \
	| grep -E "\[shot\]|ERROR|WARNING|SCRIPT|at:" | grep -v "resources still in use" || true
