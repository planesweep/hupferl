#!/bin/bash
# Werkzeug (Bereich welt): feste Kamerastellen eines Levels als Bilder.
#   shaders/welt/werkzeug/schau.sh <Level> <Zielpfad ohne Endung> "x,y,zoom;x,y,zoom" [weitere Argumente]
# Weitere Argumente: --warte=1.0  --ausschnitt=x,y,w,h  --bots  --rendering-method gl_compatibility
# GODOT = Pfad zu Godot 4.4.1 (Konsolen-Version), TESTDATEN = Ordner für Spielstände beim Testen.
set -e
cd "$(dirname "$0")/../../.."
: "${GODOT:?Bitte GODOT auf die Godot-Konsolenversion setzen}"
: "${TESTDATEN:=$PWD/.godot/testdaten}"
mkdir -p "$TESTDATEN"
export APPDATA="$(cygpath -w "$TESTDATEN")"
export GROESSE="${GROESSE:-2560x1440}"
level="$1"; out="$(cygpath -m "$2")"; ziele="$3"; shift 3
renderer=()
rest=()
while [ $# -gt 0 ]; do
	if [ "$1" = "--rendering-method" ]; then renderer=(--rendering-method "$2"); shift 2; else rest+=("$1"); shift; fi
done
[ -d .godot/imported ] || "$GODOT" --headless --path . --import >/dev/null 2>&1
timeout 180 "$GODOT" --path . "${renderer[@]}" --audio-driver Dummy --borderless --resolution "$GROESSE" --position 12000,0 \
	res://shaders/welt/werkzeug/schau.tscn -- --level="$level" --bild="$out" --ziele="$ziele" "${rest[@]}" 2>&1 \
	| grep -E "\[schau\]|ERROR|WARNING|SCRIPT|SHADER|at:|error" | grep -v "resources still in use" || true
