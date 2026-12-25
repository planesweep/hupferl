#!/bin/bash
# Wie tools/shot.sh, aber mit dem Compatibility-Renderer (Fire TV) und voller Ausgabe:
# shaders/hintergrund/werkzeug/kompat.sh <Level> <Sekunden> <Zielpfad ohne Endung> [weitere Argumente]
cd "$(dirname "$0")/../../.."
: "${GODOT:?Bitte GODOT setzen}"
: "${TESTDATEN:=$PWD/.godot/testdaten}"
mkdir -p "$TESTDATEN"
export APPDATA="$(cygpath -w "$TESTDATEN")"
export GROESSE="${GROESSE:-1920x1080}"
level="$1"; at="$2"; out="$(cygpath -m "$3")"; shift 3
timeout 120 "$GODOT" --path . --rendering-method gl_compatibility --audio-driver Dummy --borderless \
	--resolution "$GROESSE" --position 12000,0 res://tools/shot.tscn -- --level="$level" --at="$at" --shot="$out" "$@" 2>&1
