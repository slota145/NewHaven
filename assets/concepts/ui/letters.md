# Listy, Księga Przywilejów i złoto: prompty do Gemini

Prompty z 2026-12-25; **obrazki gotowe** (autor, 2026-12-25). Plan: `docs/VISION.md`, sekcja 9.
Najpierw prompt 1, potem jego gotowy obrazek dołączaj do 2. Do pierwszego kroku (listy) najważniejsze są 2, 3 i 4.
Teksty wpisuje gra, a obrazki budynków w Księdze robimy z modeli z gry.

| Prompt | Dołącz | Plik |
|---|---|---|
| 1. Księga i list na ekranie | zrzut z gry, `ui/screen_v01.jpg`, `ui/parts_v01.jpg` | `ui/letters_screen_v01` |
| 2. Części do wycięcia | obrazek 1, `ui/parts_v01.jpg`, `ui/symbols_v01.jpg` | `ui/letters_parts_v01` |
| 3. Nadawcy listów | `people/settlers_v01.jpg`, `people/clothes_town_v01.jpg`, `style/flags_v01.jpg` | `people/letter_writers_v01` |
| 4. Złoto, skrzynie i ładowanie statku | `port/quays_v01.jpg`, `people/work_poses_v01.jpg`, `ships/brig_sheet_v01.jpg` | `port/cargo_gold_v01` |

## 1. Księga i list na ekranie

```
User interface concept for a cozy voxel city-building game set in a fictional mix of the late Middle Ages and the age of sail. Two separate landscape phone screens, aspect ratio 20:9, one above the other, in exactly the same style, materials and colors as the attached interface: honey oak planks, cream parchment, thin brass corners, a little rope, wax seals, slightly stepped voxel-like edges. The attached game screenshot is the game world in the background, softly darkened.
Upper screen, a royal book of privileges: a large open leather-bound book with brass corners lying on a harbour master's desk. Five ribbon bookmarks along the top edge as tabs, each in its own color and with one simple symbol: anchor, wheat ear, hammer, house, rose; the first tab is open. On the left page a small tree of eight round medallions joined by thin ink lines, growing from left to right: some with a red wax seal (granted), one glowing gold (chosen now), some plain (available), some pale and drawn only in ink (not yet available). On the right page the chosen privilege: a title, a picture of a stone quay in deep water with a big ship, two lines of text, four goods with small progress bars, a row for gold, and one wide wooden button.
Lower screen, letters from the old continent: a cork and wood board with three open letters on cream paper, each with the small portrait of its sender in a round brass frame, a few lines of handwriting, the requested goods, the reward in a separate box, a colored wax seal; two wooden buttons below each letter. Next to them one letter that is still folded and sealed.
All buttons large enough for thumbs, nothing important in the outer corners, calm and uncluttered, high contrast. Any text is only placeholder. No real-world coats of arms, no logos, no watermarks, no photorealism.
```

## 2. Części do wycięcia

```
Game user interface asset sheet, exactly the same style, materials and colors as the attached images. Separate elements laid out on a grid with wide empty space between them, seen straight from the front, no perspective, no drop shadows, nothing overlapping. Background: one perfectly flat solid magenta (#FF00FF), and no magenta anywhere in the elements. No text, no letters, no numbers.
Row 1: large open leather book with brass corners and two completely empty parchment pages; the same book closed, with an empty round emblem.
Row 2: large empty letter sheet with slightly worn edges; the same letter folded and closed with a red wax seal; the same letter with the seal just broken.
Row 3: five ribbon bookmarks: navy, green, orange-brown, muted red, rose; each once normal and once longer (selected).
Row 4: round medallion in four states: pale ink drawing, plain parchment, glowing gold, with a red wax seal; next to it an empty progress bar and a full one in the same width.
Row 5: ten small symbols like carved and painted wood, two or three flat colors, readable at a very small size: anchor, wheat ear, hammer, house, rose, gold coin with a small sailing ship on it, small pile of gold coins, sealed letter, crate being loaded, ship with full sails.
Row 6: five wax seals with different simple signs: crown, sun, ship, ladle, heart.
Sharp clean edges, even lighting from the top left.
```

## 3. Nadawcy listów

```
Voxel art portrait sheet of eight friendly people from the old continent who write letters to a young colony, in exactly the same style, voxel size and head proportions as the attached characters. Flat-colored voxels (1 voxel = 5 cm), no textures. Fictional world, a mix of the late Middle Ages and the age of sail, navy and gold are the royal colors.
Each person as a head and shoulders portrait from the front, with a second portrait next to it showing another mood (delighted), and a small full figure in 3/4 view.
1. the king: round, good-natured, short grey beard, a crown slightly too big for him, navy coat with gold trim;
2. the royal cook: large white cap, red cheeks, a ladle in the belt;
3. a loving elderly aunt: grey bun, round glasses, knitted shawl, a basket with wool;
4. a ship captain: weathered face, three-cornered hat, navy coat, telescope;
5. a merchant woman: green velvet dress, feathered hat, a small pair of scales;
6. a master builder: rolled plans under the arm, dusty apron, pencil behind the ear;
7. a scholar: messy hair, ink stains, a stack of books and a pressed flower;
8. an admiral: tall and stern, but with a small cat sleeping on the shoulder.
Warm and gently humorous, never a caricature. Plain light grey background, even soft lighting, no text.
```

## 4. Złoto, skrzynie i ładowanie statku

```
Voxel art reference sheet for a cozy voxel city-building game, in exactly the same style, palette, voxel size and proportions as the attached images. Every voxel is a single flat color, no textures, no gradients. Fictional world, a mix of the late Middle Ages and the age of sail.
Row 1, gold, from left to right: a single coin with a simple sailing ship on it, a small leather pouch, a small iron-bound chest closed, the same chest open and full of coins, a large chest carried by two people, a neat treasury corner with a few chests and sacks.
Row 2, cargo waiting on a stone quay, 1 voxel = 10 cm: marked crates, barrels, a bundle of planks tied with rope, sacks, cheese wheels in a crate, a bale of wool; then the same goods as one tidy pile in three sizes: just begun, half full, complete and covered with a cloth and rope.
Row 3, a small wooden harbour desk under a canopy with a ledger, scales, an inkwell, a letter box and a navy pennant; front, side, top and 3/4 view.
Row 4, work poses of settlers with bending elbows, knees and waist, side view: carrying a crate up a gangplank in five steps, two people carrying a heavy chest between them, passing a sack from hand to hand onto the ship, a clerk ticking off goods in a ledger, a sailor handing over a sealed letter.
Last row, one 3/4 scene from slightly above: the attached two-masted ship moored at a stone quay, settlers loading goods over the gangplank, the clerk at the desk, a child holding a letter, a gull sitting on a crate.
Plain light grey background, even soft lighting, no text, no real-world flags or emblems.
```
