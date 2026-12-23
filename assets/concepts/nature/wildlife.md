# Zwierzyna, myśliwi i zbieracze: prompty do Gemini

**Obrazki są gotowe (2026-12-23).** Opisy: `docs/STYLE_GUIDE.md`.

Kolejność ma znaczenie: najpierw prompt 1, potem jego gotowy obrazek dołączaj do 2, 5 i 6.
Najważniejsze są 1, 2 i 3. Stroje myśliwego i zbieraczki już mamy (`people/clothes_future_v01.jpg`).

| Prompt | Dołącz | Plik |
|---|---|---|
| 1. Zwierzyna | `style/village_summer_v01.jpg`, `people/settlers_v01.jpg` | `nature/wildlife_v01` |
| 2. Ruch zwierząt | obrazek z promptu 1 | `nature/wildlife_poses_v01` |
| 3. Chata myśliwego i chata zbieraczy | `buildings/woodcutter_v01.jpg` | `buildings/hunter_gatherer_v01` |
| 4. Dary lasu | `style/village_summer_v01.jpg` | `nature/forage_v01` |
| 5. Praca | obrazek 1, `people/work_poses_v01.jpg`, `people/clothes_future_v01.jpg` | `people/hunter_poses_v01` |
| 6. Scena nastroju | obrazek 1, `style/village_summer_v01.jpg` | `nature/forest_scene_v01` |

## 1. Zwierzyna: główny arkusz

```
Voxel art reference sheet of wild forest animals for a cozy voxel city-building game, in the same style and palette as the attached images. Built from small cubic voxels (1 voxel = 5 cm), each voxel a single flat color, no textures, no gradients. Slightly stylized and friendly, with simple dark eyes, but natural proportions; every animal must be recognizable from far away by its silhouette.
Row 1: red deer family: stag with big antlers (about 1.3 m tall at the shoulder), doe without antlers, spotted fawn.
Row 2: wild boar family: big dark boar with small tusks and a bristly back (about 0.8 m tall at the shoulder), sow, three striped piglets.
Row 3: small game: brown hare, colorful cock pheasant with a long tail, plain brown hen pheasant, wild duck.
Row 4: animals that only live in the forest and are not hunted: red fox, squirrel, hedgehog, owl.
Each animal of rows 1 and 2 in side view, front view, back view, top view (orthographic) and one 3/4 view; animals of rows 3 and 4 in side view, front view and 3/4 view.
Last row: all animals in side view on one line next to a 1.7 m tall settler for comparing sizes.
Plain light grey background, even soft lighting, no shadows on the background, no text. Consistent proportions between all views.
```

## 2. Ruch zwierząt (najważniejszy dla animacji)

```
Voxel art animation key pose sheet of the animals from the attached reference sheet: exactly the same animals, colors, voxel size and proportions. Side view, each row is one movement in five steps from left to right, evenly spaced, feet on one line.
Row 1: stag walking calmly.
Row 2: stag galloping away in long leaps.
Row 3: doe grazing: head down to the grass, chewing, suddenly raising the head with ears up, looking around.
Row 4: wild boar trotting; then digging in the ground with its snout.
Row 5: hare: sitting, standing up on its hind legs, crouching, a long jump, landing.
Row 6: pheasant: walking, pecking, startled, taking off with spread wings, flying.
Row 7: doe and fawn lying down to rest in the grass, then getting up.
Last row: the stag and the boar taken apart into separate pieces: body, neck, head, antlers, ears, upper leg, lower leg with hoof, tail.
Flat-colored voxels, no textures, no motion blur. Plain light grey background, even soft lighting, no text, no arrows.
```

## 3. Chata myśliwego i chata zbieraczy

```
Voxel art building reference sheet for a cozy voxel city-building game, in exactly the same style, scale and level of detail as the attached woodcutter's hut. Everything built from cubic voxels, 1 voxel = 10 cm, each voxel a single flat color, no textures. Fictional medieval-colonial settlement at the edge of a forest.
Building A, hunter's lodge, about 8 m wide and 9 m deep with a small yard in front: dark log walls on a stone base, steep mossy shingle roof, stone chimney, antlers above the door, a rack with bows and quivers, an archery target of straw, a wooden frame with a stretched hide, a small smokehouse with thin smoke and hams, firewood.
Building B, gatherers' hut, about 7 m wide and 8 m deep with a small yard in front: pale plank and wicker walls, thatched roof with little flowers, bunches of herbs drying under the eaves, long tables with trays of drying mushrooms and berries, many wicker baskets, two straw beehives, clay jars, a small herb bed.
For each building: orthographic front, side, back and top view, two big 3/4 views, one 3/4 view without the roof showing the furnished inside, and one color variant.
Last row: separate items: empty and full baskets, hide frame, smokehouse, archery target, bow rack, drying trays, beehive, herb bunches, clay jars.
Plain light grey background, even soft lighting, no shadows on the background, no people, no text.
```

## 4. Dary lasu

```
Voxel art reference sheet of wild forest plants that people gather, for a cozy voxel city-building game, in the same style and palette as the attached image. Built from small cubic voxels (1 voxel = 5 cm), each voxel a single flat color, no textures.
Six kinds, one per row: 1. blueberry bush; 2. raspberry bush; 3. group of mushrooms (brown caps, orange chanterelles, one red one with white dots); 4. flowering herbs (chamomile, mint, lavender); 5. hazel bush with nuts; 6. wild apple tree, small and crooked.
Every kind in five states from left to right: young in spring, in flower, ripe and full, after gathering (the same plant, only without the fruits), and bare in winter with a little snow.
At the end of each row: the gathered goods in a wicker basket, and a small handful of them.
Ripe plants must be easy to notice from far away by bright spots of color.
3/4 view from slightly above, each plant on a small round patch of grass. Plain light grey background, even soft lighting, no text.
```

## 5. Praca myśliwych i zbieraczy: klatki ruchu

```
Voxel art animation key pose sheet, in exactly the same style, voxel size and proportions as the attached work poses; the clothes of the hunter and the gatherer as in the attached clothes sheet. Characters have bending elbows, knees and waist. Side view, each row is one movement in five steps from left to right, evenly spaced, feet on one line.
Row 1: hunter sneaking through grass, bent low, bow in hand.
Row 2: hunter kneeling behind a bush, taking an arrow from the quiver, drawing the bow, aiming, releasing.
Row 3: hunter kneeling on the ground and looking at animal tracks, then pointing ahead.
Row 4: two hunters carrying a deer hanging from a long pole on their shoulders, walking; calm and respectful, no blood, no wounds.
Row 5: hunter walking home with two pheasants and a hare on the belt.
Row 6: gatherer woman picking berries from a bush into a basket on her arm.
Row 7: gatherer crouching, cutting a mushroom with a small knife, looking at it, putting it into the basket.
Row 8: gatherer reaching up for apples, then walking home with a full wicker basket on the back.
Flat-colored voxels, no textures, no motion blur. Plain light grey background, even soft lighting, no text, no arrows.
```

## 6. Scena nastroju

```
Cozy voxel art scene: early summer morning at the edge of a forest near a small medieval-colonial settlement, light mist between the trees, warm sunbeams. The animals from the attached reference sheet live here calmly: a herd of deer grazes in a clearing, a stag watches with raised head, a fawn stands by its mother, wild boar piglets follow the sow under the oaks, a hare sits in the grass, two pheasants fly up from a bush.
Far away a hunter in green hides behind a bush, two gatherer women with wicker baskets pick berries and mushrooms on the other side. Behind them the roofs of the village with thin smoke, and the sea.
Flat-colored voxels, no textures, soft shadows, tilt-shift miniature look, high-angle view like a city-building game. No text.
```

Gdy wynik jest blisko: `Keep everything exactly the same, only change: ...`
