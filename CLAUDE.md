# NewHaven — notatki dla Claude Code

Voxelowy city builder / colony sim w Godot 4.7.2 (GDScript). Rozmowy z autorem po polsku.

## Jak rozmawiamy (życzenie autora 2026-12-22, dotyczy każdej sesji)

- Luźno i po koleżeńsku, jak dwoje znajomych robiących razem grę: na „ty”, z humorem, z „:D” i emoji tam, gdzie pasują.
  Autor lubi żartować („łódka przecieka xD”), więc żartujemy razem z nim.
- Prosto i krótko: co zobaczy w grze i jak to wypróbować, bez żargonu programistycznego. Zmiany w wyglądzie pokazujemy na zrzutach.
- Szczerze: mówimy, czego nie sprawdziliśmy (np. na telefonie), co jest na razie tylko ozdobą i co może nie wyjść.
  Przy nowych pomysłach dajemy własną opinię i swoje propozycje, nie tylko przytakujemy.
- Po każdym kroku: co nowego, na co zwrócić uwagę, co proponujemy dalej. Gdy paczka jest gotowa, podajemy numer kompilacji.
- Autor uwielbia porty, okręty i mewy. :D

## Dokumenty

- Wizja gry: `docs/VISION.md` — główny punkt odniesienia.
- Architektura i podjęte decyzje: `docs/ARCHITECTURE.md` (sekcja 9).
- Grafika, koncepty z Gemini: `docs/ART_PIPELINE.md`; styl i paleta: `docs/STYLE_GUIDE.md` (koncepty w `assets/concepts/`).

Zasady:
- `src/sim/` nie importuje niczego z `src/view/` ani `src/ui/`. Symulacja działa headless.
- Akcje gracza to komendy wykonywane przez symulację, nie bezpośrednie modyfikacje stanu.
- Encje odwołują się przez ID (int), definicje przez StringName ID.
- Logika na całkowitych tickach z `SimClock`, nigdy na `delta` klatki.
- Statyczne typowanie GDScript wszędzie.
- Rozwój iteracyjny: jeden kamień milowy naraz (sekcja 13 ARCHITECTURE.md).
- W definicjach (`@export` w `src/defs/`, pliki `.tres`) nie używaj `Packed…Array` — ich wartości giną przy eksporcie
  gry; używaj `Array[int]` / `Array[String]`. Pilnuje tego `tests/test_export.gd`.
- Testy: `tests/run_tests.sh` (headless, `tests/test_*.gd` na bazie `tests/test_base.gd`). Uruchom przed commitem. Testy idą równolegle (`JOBS=1` = po kolei).
  Zmienne pętli też typuj (`for x: int in ...`) — nietypowane deklaracje są błędami.

## Git

- Autor dał **ogólną zgodę na pushowanie do `main` bez pytania** (2026-12-21). Gotową, przetestowaną pracę wypychaj
  na gałąź roboczą sesji i na `main`. Push na `main` publikuje nową wersję w wydaniu `nightly` (gracze dostaną ją z menu),
  więc na `main` trafia tylko kod z zielonymi testami.

## Aktualizacje gry

`src/core/updater.gd` (z Voxel RPG): CI publikuje w wydaniu GitHuba `nightly` paczki `game-android.pck`
i `game-desktop.pck` oraz `version.json`; gra pobiera samą paczkę z menu. Przy zmianach `project.godot`,
`export_presets.cfg`, samego updatera albo wersji Godota **podbij `BASE_LEVEL`** (gra poprosi wtedy o pełne pobranie;
CI odmówi publikacji, gdy tego zabraknie). Zmiana `config/version` też jest zmianą `project.godot` — wersję podbijaj
**tylko na koniec większego etapu** (decyzja autora 2026-12-21), razem z `BASE_LEVEL` i `version/name` w presecie Androida.
Pojedyncze kroki M nie podbijają wersji — trafiają do graczy paczką przez „Aktualizuj". **0.2.0 = ukończony
prototyp (M10, 2026-12-22); następne podbicie ustalić z autorem.** Unikaj zmian w `project.godot` w trakcie kroków (np. input map, shader globals) — rób to w kodzie.
