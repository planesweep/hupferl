#!/bin/bash
# Abwechselnd messen, damit beide Varianten unter gleichen Bedingungen laufen:
# shaders/hintergrund/werkzeug/vergleich.sh <Level> <Runden> <Variante A> <Variante B>
# Variante: "-" für das volle Bild, sonst z. B. "--hg-aus=alles".
cd "$(dirname "$0")/../../.."
level="$1"; runden="$2"; a="$3"; b="$4"
messe() {
	local arg="$1"; [ "$arg" = "-" ] && arg=""
	tools/shot.sh "$level" 8 "$PWD/.godot/messung" $arg 2>&1 | grep -oE "Mittel [0-9.]+ ms" | grep -oE "[0-9.]+"
}
wa=(); wb=()
for i in $(seq "$runden"); do
	wa+=("$(messe "$a")"); wb+=("$(messe "$b")")
done
min() { printf '%s\n' "$@" | sort -n | head -1; }
echo "Level $level  A ($a): min $(min "${wa[@]}")  [${wa[*]}]"
echo "Level $level  B ($b): min $(min "${wb[@]}")  [${wb[*]}]"
