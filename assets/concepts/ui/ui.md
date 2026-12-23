# Interfejs: prompty do Gemini

Pomysł autora (2026-12-23). Najpierw prompt 1 (jak to ma wyglądać), potem jego gotowy obrazek dołączaj do 2 i 3.
Gra składa interfejs sama: teksty pisze czcionką z polskimi literami, a z obrazków bierze ramki, deski, pergamin i symbole.
Ikony towarów i budynków robimy z modeli z gry, nie z Gemini.

**Wszystkie trzy obrazki są od 2026-12-23**: `screen_v01.jpg`, `parts_v01.jpg`, `symbols_v01.jpg`.

| Prompt | Dołącz | Plik |
|---|---|---|
| 1. Cały ekran | zrzut z gry, `style/village_summer_v01.jpg`, `style/flags_v01.jpg` | `ui/screen_v01` |
| 2. Części do wycięcia | obrazek z promptu 1 | `ui/parts_v01` |
| 3. Symbole | obrazek z promptu 1 | `ui/symbols_v01` |

## 1. Cały ekran

```
User interface concept for a cozy voxel city-building game set in a fictional mix of the late Middle Ages and the age of sail. Landscape phone screen, aspect ratio 20:9. Use the attached game screenshot as the game world in the background and keep it clearly visible: the interface covers at most a quarter of the screen.
Style: warm and handcrafted, like the desk of a harbour master: light oak planks, parchment, thin brass corners, a little rope, small wax seals. Simple chunky shapes with slightly stepped voxel-like edges that match the blocky world. Calm and uncluttered, soft shadows, high contrast between text and background, colors taken from the attached images (honey wood, cream parchment, slate blue, muted red, brass).
Layout: top left a small plaque with the season, the day and a tiny sun dial, next to it round buttons for pause and three speeds. Top center a narrow plank with five groups of goods, each with one small 3D icon and a number. Top right one round menu button. Bottom center one row of six large round category buttons (roads, homes, food, workshops, harbour, decorations); above it an opened tray with five building cards, each with a small 3D picture of a building and its cost. On the right an open parchment panel of a selected building: a title, a small picture, two lines of text, three worker portraits, two buttons. Above one settler in the world a small friendly speech bubble.
All buttons large enough for thumbs, nothing important in the outer corners. Any text is only placeholder. No logos, no watermarks, no photorealism.
```

## 2. Części do wycięcia

```
Game user interface asset sheet, exactly the same style, materials and colors as the attached interface concept. Separate elements laid out on a grid with wide empty space between them, seen straight from the front, no perspective, no drop shadows, nothing overlapping. Background: one perfectly flat solid magenta (#FF00FF), and no magenta anywhere in the elements.
All elements are empty: no text, no numbers, no icons.
Row 1: large parchment panel with wooden frame and brass corners; medium parchment panel; dark wooden panel. The edges and the middle are plain and even, so each panel can be stretched without visible distortion; decoration only in the corners.
Row 2: wide wooden button in four states: normal, highlighted, pressed, disabled.
Row 3: round wooden button in the same four states; round brass frame for a portrait.
Row 4: long narrow plank for the top bar; building card in two states: normal, selected; tab in two states.
Row 5: speech bubble with a small tail; round thought bubble; ribbon for headings; wax seal without a sign.
Row 6: slider track, slider knob, empty progress bar, full progress bar, checkbox empty and checked, close button frame.
Sharp clean edges, even lighting from the top left, the same thickness of frames in all elements.
```

## 3. Symbole

```
Icon sheet for the same game interface as in the attached image. 24 simple symbols on a 6 by 4 grid, all the same size, centered, with wide empty space between them. Each symbol looks like a small carved and painted wooden piece with slightly stepped voxel-like edges, two or three flat colors, readable at a very small size. Background: one perfectly flat solid magenta (#FF00FF), and no magenta in the symbols. No text, no frames, no shadows.
Row 1: road, house, bread loaf (food), hammer (workshops), anchor (harbour), flower pot (decorations).
Row 2: spring blossom, summer sun, autumn leaf, snowflake, moon, bell.
Row 3: two people, heart, cradle, wedding rings, open book (chronicle), letter with a seal.
Row 4: pause, play, fast forward, gear (settings), speaker (sound), musical note.
```
