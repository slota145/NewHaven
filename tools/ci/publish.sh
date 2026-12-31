#!/usr/bin/env bash
# Publishes build/ (tools/build.sh) as the GitHub release "nightly": full installs, update packs, version.json.
# version.json goes last, so a game never sees a new build before its pack is there.
# Needs GH_TOKEN with contents: write (CI) and GITHUB_REPOSITORY.
set -euo pipefail

project="$(cd "$(dirname "$0")/../.." && pwd)"
out="$project/build"
tag="nightly"
read -r build commit version < <(python3 -c 'import json,sys; v=json.load(open(sys.argv[1])); print(v["build"], v["commit"], v["version"])' "$out/version.json")
notes="Najnowsza wersja testowa: $version, kompilacja $build (kod $commit).

- Android: pobierz \`NewHaven.apk\` na telefonie i zainstaluj. Kolejne wersje gra pobiera sama (przycisk „Aktualizuj” w menu).
- Windows / Linux: pobierz i rozpakuj \`NewHaven-windows.zip\` albo \`NewHaven-linux.zip\`.

Pliki \`game-*.pck\` i \`version.json\` służą aktualizacjom w grze."

# GitHub hiccups now and then (HTTP 500), and --clobber has deleted the old files by then: try again rather than leave none.
again() {
    local n
    for n in 1 2 3 4 5; do
        "$@" && return 0
        echo "Try $n failed: $1 $2 $3"
        sleep $((n * 15))
    done
    return 1
}

if ! gh release view "$tag" --repo "$GITHUB_REPOSITORY" >/dev/null 2>&1; then
    gh release create "$tag" --repo "$GITHUB_REPOSITORY" --prerelease --title "Wersja testowa (nightly)" --notes "$notes"
fi
again gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber \
    "$out/NewHaven.apk" "$out/NewHaven-windows.zip" "$out/NewHaven-linux.zip" \
    "$out/game-android.pck" "$out/game-desktop.pck"
again gh release upload "$tag" --repo "$GITHUB_REPOSITORY" --clobber "$out/version.json"
again gh release edit "$tag" --repo "$GITHUB_REPOSITORY" --title "Wersja testowa $version (kompilacja $build)" --notes "$notes"
echo "Published build $build: https://github.com/$GITHUB_REPOSITORY/releases/tag/$tag"
