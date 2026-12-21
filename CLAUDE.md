# NewHaven — notatki dla Claude Code

Voxelowy city builder / colony sim w Godot 4.7.2 (GDScript). Rozmowy z autorem po polsku.

- Wizja gry: `docs/VISION.md` — główny punkt odniesienia.
- Architektura (propozycja, w trakcie dyskusji): `docs/ARCHITECTURE.md`.

Zasady (obowiązują, gdy zaczniemy kodować):
- `src/sim/` nie importuje niczego z `src/view/` ani `src/ui/`. Symulacja działa headless.
- Akcje gracza to komendy wykonywane przez symulację, nie bezpośrednie modyfikacje stanu.
- Encje odwołują się przez ID (int), definicje przez StringName ID.
- Logika na całkowitych tickach z `SimClock`, nigdy na `delta` klatki.
- Statyczne typowanie GDScript wszędzie.
- Rozwój iteracyjny: jeden kamień milowy naraz (sekcja 13 ARCHITECTURE.md).
