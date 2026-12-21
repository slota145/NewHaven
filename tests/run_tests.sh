#!/usr/bin/env bash
# Runs every headless test (tests/test_*.gd) and sums up. Used by CI and on Linux.
# A test fails on a non-zero exit code, a FAIL line, or a script error printed by Godot.
# Usage: tests/run_tests.sh [path to godot]   (default: $GODOT or "godot")
set -uo pipefail

project="$(cd "$(dirname "$0")/.." && pwd)"
godot="${1:-${GODOT:-godot}}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT

echo "Importing resources..."
"$godot" --headless --path "$project" --import >"$out/import.txt" 2>&1 || true

# Every test is its own Godot process, so they run side by side (one per CPU core; JOBS=1 for one at a time).
run_one() {
    local name="$1" args=()
    [[ "$name" == "test_updater.gd" ]] && args=(-- --with-updates)
    timeout 180 "$godot" --headless --path "$project" -s "res://tests/$name" "${args[@]}" >"$out/$name.txt" 2>&1
    echo $? >"$out/$name.code"
}
export -f run_one
export godot project out
names=()
for test in "$project"/tests/test_*.gd; do
    [[ "$(basename "$test")" != "test_base.gd" ]] && names+=("$(basename "$test")")
done
printf '%s\n' "${names[@]}" | xargs -P "${JOBS:-$(nproc)}" -I{} bash -c 'run_one {}'

failed=0
for name in "${names[@]}"; do
    code="$(cat "$out/$name.code" 2>/dev/null || echo 99)"
    errors="$(grep -E "SCRIPT ERROR|Parse Error|Failed to load script|Attempted to|Error calling" "$out/$name.txt" | head -5)"
    if [[ $code -ne 0 || -n "$errors" ]] || grep -q "^FAIL" "$out/$name.txt"; then
        failed=$((failed + 1))
        echo "[FAIL] $name (exit $code)"
        grep -E "^FAIL" "$out/$name.txt" | sed 's/^/    /'
        [[ -n "$errors" ]] && echo "$errors" | sed 's/^/    /'
        [[ $code -ne 0 && $code -ne 1 ]] && tail -20 "$out/$name.txt" | sed 's/^/    /'
    else
        echo "[OK]   $name ($(grep -c "^OK" "$out/$name.txt") checks)"
    fi
done
echo
if [[ $failed -eq 0 ]]; then echo "All tests passed."; else echo "Failed: $failed"; fi
exit $failed
