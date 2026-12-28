#!/bin/bash
# Runs every test, in parallel. Set GODOT to the Godot 4.6 binary.
cd "$(dirname "$0")/.." || exit 1
godot=${GODOT:-godot}
# A fresh clone has no imported pictures or sounds yet.
[ -d .godot/imported ] || "$godot" --headless --path . --import > /dev/null 2>&1
others=$(sed -n 's/^const TESTS = \[\(.*\)\]$/\1/p' tests/run.gd | tr -d '",' | tr ' ' '\n' | grep -v '^levels_')
parts=("levels_0" "levels_1" "levels_2" "levels_3" "levels_4" "levels_5"
	"$(sed -n '1~4p' <<< "$others" | tr '\n' ' ')"
	"$(sed -n '2~4p' <<< "$others" | tr '\n' ' ')"
	"$(sed -n '3~4p' <<< "$others" | tr '\n' ' ')"
	"$(sed -n '4~4p' <<< "$others" | tr '\n' ' ')")
pids=()
for part in "${parts[@]}"; do
	# shellcheck disable=SC2086
	"$godot" --headless --path . --fixed-fps 60 -s tests/run.gd -- $part &
	pids+=($!)
done
failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
exit $failed
