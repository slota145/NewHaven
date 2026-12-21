# Koncept: fikcyjne flagi i herby

Gra potrzebuje co najmniej dwóch symboli:
- **flagi Starego Królestwa** (stolica na starym kontynencie) — na statkach królewskich, urzędzie portowym, zamówieniach królewskich,
- **flagi kolonii gracza** — na budynkach osad, statkach gracza, w menu.

Dobrze, gdy flaga kolonii wywodzi się z flagi królestwa (te same barwy, inny znak) — od razu widać związek ze stolicą.
Flagi w voxelach muszą być **proste**: 2–3 kolory z palety, jeden wyraźny znak, czytelny przy 20–30 voxelach szerokości.

## Prompt

```
Design sheet of fictional heraldry for a cozy voxel city-building game set in an invented world that mixes
medieval and colonial-era aesthetics. Fictional flags and coats of arms only, not resembling any real
country's flag or symbol: no tricolors, no crosses of real nations, no real coats of arms.
Show:
1. The flag of the Old Kingdom (the homeland across the sea): royal, deep blue and gold,
   with a simple bold emblem such as a stylized crowned ship, a sun or a lighthouse.
2. The flag of the new colony: derived from the Old Kingdom's flag (same colors), but with a new emblem
   that suggests a new land, e.g. a tree, a compass star or an anchor with a sprouting branch.
3. A small banner/pennant version of each, for ship mastheads.
4. Each flag also shown as simple low-resolution voxel art (about 24 x 16 voxels), flat colors, no gradients.
Clean flat design, plain light background, each item labeled.
```

Po wybraniu flag dopisz ich opis (barwy + znak) do promptów portu, statków i miast, np.:
`Flags on ships and buildings: deep blue flag with a golden crowned ship (the Old Kingdom).`

## Wybrane flagi (v01) — `flags_v01.jpg`

**Stare Królestwo:** granatowe pole, złota ramka z celtyckimi narożnikami, złoty **żaglowiec z koroną** i złote **słońce**.
Proporzec: granatowy, złoty obrys, żaglowiec i słońce.

**Kolonia (Nowa Przystań):** pole podzielone ukośnie na granatowe i złote ćwiartki, morski (teal) ukośny krzyż
z falistymi pasami, w środku **kotwica z różą wiatrów i zieloną gałązką**. Proporzec: granatowy, kotwica z różą wiatrów i gałązka.

Do promptów:
- `Old Kingdom flag: deep blue field, golden border, a golden crowned sailing ship and a golden sun.`
- `Colony flag: diagonally quartered deep blue and gold, teal saltire with wavy stripes, a teal and gold anchor with a compass rose and a green sprig in the center.`

**Wersje voxelowe** z arkusza są za mało czytelne (zwłaszcza flaga kolonii — za dużo szczegółów na 24×16).
W grze robimy uproszczone wersje ręcznie: dla kolonii same ćwiartki + ukośny krzyż + mała kotwica,
dla królestwa granat, złota ramka i sylwetka statku. Kolory z palety: granat `#2c4a7a`, złoto `#c9a23e`, morski `#2f8aa0`, zieleń `#5c7f2c`.
