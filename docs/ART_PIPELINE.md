# NewHaven — proces tworzenia grafiki

> Koncepty i referencje generujemy w **Gemini (Nano Banana 3)**, modele voxelowe budujemy na ich podstawie.
> Wizja: [VISION.md](VISION.md) · Architektura: [ARCHITECTURE.md](ARCHITECTURE.md) · Styl i paleta: [STYLE_GUIDE.md](STYLE_GUIDE.md)

## 1. Przepływ pracy

```
1. Koncept nastroju      →  jak ma wyglądać scena (port o zachodzie, wioska zimą)
2. Arkusz referencyjny   →  jeden obiekt z kilku stron, w rzutach
3. Model voxelowy        →  MagicaVoxel, na podstawie arkusza, w skali 10 cm
4. Import do Godota      →  assets/vox/ → mesh z kolorami w wierzchołkach
5. Sprawdzenie w grze    →  z każdej strony (swobodna kamera!), w dzień, w nocy, zimą
```

Do kroku 3 najbardziej przydają się **rzuty ortograficzne** (przód, bok, tył, góra) na jednolitym tle oraz widok 3/4. Koncepty nastroju służą do ustalania klimatu, kolorów i oświetlenia — nie do modelowania.

## 2. Styl gry (do wklejania w prompty)

- grafika voxelowa, voxel ≈ 10 cm (człowiek ≈ 18 voxeli wysokości),
- cozy, ciepła, kolorowa, ale nie krzykliwa paleta,
- bez tekstur — każdy voxel to jeden kolor,
- miękkie światło, delikatne cienie, lekko bajkowy klimat,
- epoka: **fikcyjna mieszanka średniowiecza i kolonializmu** — zamki, mury i gotyckie kościoły obok palisad, fortów i żaglowców; drewno, kamień, żagle, dachówka/strzecha,
- **tylko fikcyjne flagi i herby** — nigdy flagi realnych państw (w promptach: „fictional flags and heraldry, not resembling any real country").

**Wspólna paleta:** warto szybko ustalić stałą paletę (np. 64 kolory) i trzymać jej się w MagicaVoxel. Dzięki temu wszystkie modele będą do siebie pasować, a pory roku (shader zmieniający kolory) zadziałają na wszystkim jednakowo. Paleta z pierwszych dobrych konceptów może posłużyć jako baza.

## 3. Szablony promptów

Prompty po angielsku zwykle dają bardziej przewidywalne wyniki, ale po polsku też działają.

### Arkusz referencyjny obiektu

```
Voxel art reference sheet of a [OBIEKT, np. small two-storey timber-framed colonial house],
cozy colorful style, each voxel is a single flat color, no textures.
Show: front view, side view, back view, top view (orthographic), and one 3/4 isometric view.
Plain light grey background, even soft lighting, no shadows on background.
Approximate size: [np. 6 m x 8 m footprint, 7 m tall] (1 voxel = 10 cm).
Consistent proportions between all views.
```

### Koncept nastroju

```
Cozy voxel art scene of [SCENA, np. a busy harbor of a colonial town at sunset],
[szczegóły: stone quays, wooden piers, a three-masted ship being unloaded by a crane,
crates and barrels, fishermen, seagulls], warm colorful palette, soft lighting,
tilt-shift miniature look, viewed from a high angle like a city-building game.
```

### Statek

```
Voxel art reference sheet of a [KLASA, np. small two-masted merchant brig], cozy colorful style,
flat-colored voxels, no textures. Show side view, front view, top view (orthographic)
and a 3/4 view, both with sails unfurled and with sails furled.
Plain light grey background. Hull length about [np. 20 m] (1 voxel = 10 cm).
Separate clearly: hull, masts, sails, rigging, flags.
```

Rozdzielenie kadłuba, masztów, żagli i flag jest ważne — w grze to osobne części animowane (żagle, flagi) lub chowane na dalekim zoomie.

## 4. Wskazówki dla spójności

- **Obraz-kotwica stylu:** gdy wyjdzie koncept, który idealnie trafia w klimat, dołączaj go jako referencję do kolejnych promptów („in the same style as the attached image").
- Ten sam opis oświetlenia i palety w każdym prompcie.
- Arkusze generuj **na jednolitym tle** — łatwiej odczytać kształt i kolory.
- Wymiary podawaj w metrach i przeliczaj na voxele: footprint 6 × 8 m = 60 × 80 voxeli w MagicaVoxel.
- Nano Banana nie wygeneruje „prawdziwych" voxeli w skali — obraz to referencja kształtu, proporcji i kolorów, nie gotowy model.

## 5. Przechowywanie

```
assets/concepts/
├── style/          # obrazy-kotwice stylu, paleta
├── buildings/      # house_small_v01.png + house_small_v01.md (prompt)
├── port/
├── ships/
├── people/
└── nature/
```

Folder `assets/concepts/` ma plik `.gdignore`, więc Godot go nie importuje i koncepty nie trafiają do gry.
Obok każdego obrazu plik `.md` z użytym promptem — żeby dało się wrócić i wygenerować wariant w tym samym stylu.

## 6. Opcjonalnie

- **Generowanie z tego środowiska:** sesje Claude Code w chmurze mają połączenie z API Gemini, ale klucz podpięty na dzień 2026-12-21 jest zablokowany dla tej usługi po stronie Google (`API_KEY_SERVICE_BLOCKED`). Po odblokowaniu Generative Language API dla tego klucza (albo podpięciu innego) Claude może sam generować koncepty według szablonów i zapisywać je w `assets/concepts/`. Gotowe prompty startowe: `assets/concepts/style/`.
- **Obraz → model 3D:** narzędzia typu image-to-3D mogą zrobić z arkusza bryłę, którą da się zvoxelizować jako punkt startowy w MagicaVoxel. Do przetestowania — na voxelowym stylu wyniki bywają nierówne.
