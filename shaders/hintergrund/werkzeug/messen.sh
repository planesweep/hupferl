#!/bin/bash
# GPU-Zeit messen: shaders/hintergrund/werkzeug/messen.sh <Level> [Läufe] [--hg-aus=...]
# Misst mehrmals (andere Programme teilen sich die Grafikkarte) und meldet das Minimum der Mittelwerte.
cd "$(dirname "$0")/../../.."
level="$1"; laeufe="${2:-4}"; shift 2 || shift $#
werte=()
for i in $(seq "$laeufe"); do
	z=$(tools/shot.sh "$level" 8 "$PWD/.godot/messung" "$@" 2>&1 | grep -oE "Mittel [0-9.]+ ms" | grep -oE "[0-9.]+")
	werte+=("$z")
done
printf '%s\n' "${werte[@]}" | sort -n | awk -v l="$level" -v a="$*" 'NR==1{min=$1} {w=w" "$1} END{printf "Level %s %s: Minimum %.2f ms (alle:%s)\n", l, a, min, w}'
