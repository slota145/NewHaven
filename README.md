# NewHaven

Spokojna, voxelowa gra ekonomiczna o kolonizacji nowego kontynentu (Godot 4.7.2, GDScript, PC + Android).

- Wizja gry: [docs/VISION.md](docs/VISION.md)
- Architektura i decyzje: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Grafika i koncepty: [docs/ART_PIPELINE.md](docs/ART_PIPELINE.md)

## Pobieranie i aktualizacje

Najnowsza wersja testowa leży w wydaniu [`nightly`](https://github.com/slota145/NewHaven/releases/tag/nightly)
(Android `NewHaven.apk`, Windows i Linux jako `.zip`). CI publikuje je po każdym pushu na `main`.

Zainstalowana gra aktualizuje się **z poziomu menu** (przycisk „Aktualizuj"): pobiera z wydania `nightly` tylko paczkę
z grą (`game-android.pck` albo `game-desktop.pck`, kilka MB) zamiast całej aplikacji. Nowa wersja działa po ponownym
uruchomieniu gry. Działa tak samo jak w Voxel RPG.

Paczka nie przenosi zmian w `project.godot`, `export_presets.cfg`, `src/core/updater.gd` ani nowej wersji Godota.
Wtedy trzeba podbić `BASE_LEVEL` w `src/core/updater.gd`, a gra poprosi o pobranie całości. CI nie opublikuje wersji,
jeśli o tym zapomnisz. Numer wersji gry też leży w `project.godot`, więc zmiana wersji (np. na koniec etapu)
zawsze oznacza pełne pobranie.

## Testy

```
tests/run_tests.sh            # Linux / CI
powershell -ExecutionPolicy Bypass -File tests/run_tests.ps1 -Godot <Godot_console.exe>   # Windows
```

Testy są headless (`tests/test_*.gd`, prosty framework z `tests/test_base.gd`).

## Zrzuty ekranu

`tools/screenshot.sh` robi zrzuty menu i ekranu gry o różnych porach dnia i roku (Linux, także bez monitora: Xvfb).

## Budowanie

`tools/build.sh` buduje wszystko do `build/` (APK, Windows, Linux, paczki `.pck`, `version.json`).
APK jest podpisany kluczem testowym z repozytorium (`tools/android/debug.keystore`) — to **nie** jest klucz do Google Play.
