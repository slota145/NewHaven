# Zwierzęta hodowlane: prompty do Gemini

Prompty z 2026-12-24; **obrazki gotowe** (autor, 2026-12-24). Plan: `docs/VISION.md`, „Zwierzęta hodowlane”.
Najpierw prompt 1, potem jego gotowy obrazek dołączaj do 2, 3, 5 i 6. Najważniejsze są 1, 2 i 3.

| Prompt | Dołącz | Plik |
|---|---|---|
| 1. Zwierzęta | `nature/wildlife_v01.jpg`, `people/settlers_v01.jpg` | `nature/livestock_v01` |
| 2. Ruch zwierząt | obrazek 1, `nature/wildlife_poses_v01.jpg` | `nature/livestock_poses_v01` |
| 3. Kurnik i pastwiska | obrazek 1, `buildings/house_details_v01.jpg`, `buildings/fields_v01.jpg` | `buildings/livestock_buildings_v01` |
| 4. Towary | `buildings/vegetables_v01.jpg` | `buildings/livestock_goods_v01` |
| 5. Praca | obrazek 1, `people/work_poses_v01.jpg`, `people/clothes_land_v01.jpg` | `people/livestock_work_poses_v01` |
| 6. Zejście ze statku (dla nastroju) | obrazek 1, `style/village_summer_v01.jpg`, `port/quays_v01.jpg` | `nature/livestock_arrival_v01` |

## 1. Zwierzęta: główny arkusz

```
Voxel art reference sheet of farm animals for a cozy voxel city-building game, in exactly the same style, palette and voxel size as the attached images. Built from small cubic voxels (1 voxel = 5 cm), each voxel a single flat color, no textures, no gradients. Slightly stylized and friendly, with simple dark eyes, but natural proportions; every animal must be recognizable from far away by its silhouette and one main color.
Row 1: chickens: white hen, rust-brown hen, speckled hen, proud rooster with a colorful tail and a big red comb, three yellow chicks.
Row 2: sheep: ewe with thick cream wool and a dark face, the same ewe freshly shorn and visibly thin, ram with curled horns, white lamb.
Row 3: pigs: big pink sow with floppy ears, boar with dark patches, three small piglets.
Row 4: cows: brown and white cow with an udder and short horns, black and white cow, strong brown bull, light brown calf.
Each adult animal in side view, front view, back view, top view (orthographic) and one 3/4 view; the young ones in side view, front view and 3/4 view.
Last row: all animals in side view on one line next to a 1.7 m tall settler for comparing sizes.
Plain light grey background, even soft lighting, no shadows on the background, no text. Consistent proportions between all views.
```

## 2. Ruch zwierząt (najważniejszy dla animacji)

```
Voxel art animation key pose sheet of the farm animals from the attached reference sheet: exactly the same animals, colors, voxel size and proportions. Side view, each row is one movement in five steps from left to right, evenly spaced, feet on one line.
Row 1: hen walking, pecking, scratching the ground with one foot, then sitting down on a nest.
Row 2: startled hen running away with flapping wings, funny but not silly; next to it the rooster stretching up and crowing.
Row 3: sheep walking; then grazing with the head down and looking up while chewing.
Row 4: lamb jumping for joy with all four legs in the air.
Row 5: pig trotting; then digging with its snout; then rolling happily in the mud.
Row 6: cow walking calmly, the tail swinging.
Row 7: cow grazing, lying down, chewing while lying, getting up.
Row 8: calf drinking milk from its mother; chicks walking in a line behind the hen.
Last row: one hen, one sheep, one pig and one cow taken apart into separate pieces: body, neck, head, ears, horns or comb, wing, upper leg, lower leg, tail, and the wool of the sheep as a separate piece.
Flat-colored voxels, no textures, no motion blur. Plain light grey background, even soft lighting, no text, no arrows.
```

## 3. Kurnik i pastwiska z szopami

```
Voxel art building reference sheet for a cozy voxel city-building game, in exactly the same style, palette and level of detail as the attached images, with the animals from the attached animal sheet. Everything built from cubic voxels, 1 voxel = 10 cm, a person is 18 voxels tall, each voxel a single flat color, no textures. Fictional medieval-colonial village.
Top left, chicken coop, plot about 5 x 4 m, NOT a simple rectangle: a small plank house on short posts with a shingle roof and a lower nesting box wing on one side, so that it is L-shaped from above; a little ramp, a round door, a perch, straw, a feeding bowl. No fence, the hens walk freely around it. Show front, side, back and top view, a big 3/4 view, and one 3/4 view without the roof with nests and eggs inside.
Top right, three small open shelters that stand in the corner of a pasture, each in 3/4 view from the front, 3/4 view from the back, and top view: A. sheepfold, L-shaped, about 5 x 4 m, wicker walls and a thatched roof; B. pigsty, about 4 x 4 m, low fieldstone walls, a mossy shingle roof on one half and an open muddy yard on the other; C. cowshed, about 7 x 5 m, timber frame with planks, a thatched roof, stalls and a hay loft.
Middle: the cowshed enlarged by a side wing with a small dairy, L-shaped from above, with milk cans and a cheese shelf.
Bottom: a high-angle view of three pastures with free, irregular, curved outlines that follow gentle hills, not rectangles, each with a low wooden fence, an open gate and its shelter in one corner: sheep on short grass, pigs with a mud puddle, cows with a hay rack.
Along the right edge, separate items: fence piece, corner post, gate closed, gate open, feeding trough, water trough, hay rack full and empty, haystack, mud puddle, salt lick, milking stool, nest with eggs.
Simple, chunky shapes that read well from far away. Plain light grey background, even soft lighting, no text.
```

## 4. Towary

```
Voxel art reference sheet of farm goods for a cozy voxel city-building game, in exactly the same style, palette and voxel size as the attached image. Every voxel is a single flat color, no textures, no gradients.
Seven goods, one per row: 1. eggs; 2. milk; 3. cheese; 4. raw wool; 5. hay; 6. manure, clean and funny, not disgusting; 7. egg pancakes from the village bakery.
For each good, from left to right: a single piece as carried in one hand, a small portion carried in both hands, a full container (basket of eggs, wooden milk can, crate with cheese wheels, sack of wool, tied hay bundle, wheelbarrow of manure, tray of pancakes), a big pile or stack for a storehouse, and one very simple large icon view that stays readable at a small size.
Each good must be recognizable from far away by one main color and its silhouette.
3/4 view from slightly above. Plain light grey background, even soft lighting, no shadows on the background, no text.
```

## 5. Praca przy zwierzętach

```
Voxel art character sheet, in exactly the same style, voxel size and proportions as the attached sheets, with the animals from the attached animal sheet. Cozy fictional medieval-colonial settlement, flat-colored voxels (1 voxel = 5 cm), no textures. Characters have bending elbows, knees and waist.
Row 1: four professions, each as a man and a woman in front view and 3/4 view: poultry keeper with a yellow headscarf or cap and an apron full of grain; shepherd with a long crook, a wide grey felt hat and a cream wool cloak; swineherd with a rust-red cap, rolled-up trousers and muddy boots; cowherd with a blue apron, a white cap and a milking stool.
Then each row is one movement in five steps from left to right, side view, evenly spaced, feet on one line.
Row 2: poultry keeper scattering grain in a wide bow for the hens; then taking an egg from a nest and putting it into a basket.
Row 3: shepherd shearing a calm sitting sheep with hand shears, the wool falling off in one big piece, the thin sheep walking away looking a little offended.
Row 4: swineherd emptying a bucket of vegetables into a trough, pigs hurrying to it.
Row 5: cowherd sitting on a stool and milking a cow into a wooden bucket; carrying two buckets on a shoulder yoke.
Row 6: worker lifting hay with a wooden fork into a hay rack.
Row 7: worker stirring milk in a kettle, pressing cheese into a round form, putting the wheel on a shelf.
Row 8: worker leading a stubborn cow on a rope, pulling, giving up, offering it some hay, the cow follows happily.
Funny and endearing, not silly. Plain light grey background, even soft lighting, no text, no arrows.
```

## 6. Zejście ze statku (dla nastroju)

```
Cozy voxel art scene: a sunny spring morning in the harbor of a small medieval-colonial settlement. A wooden sailing ship lies at the stone quay and the first farm animals of the village, exactly as in the attached animal sheet, come ashore: a brown and white cow walks carefully down the wide gangway behind a sailor with a rope, a calf looks out from the deck, two sheep already stand on the quay, a pig escapes between the barrels, hens look out of a wicker cage and one hen sits proudly on a bollard next to a surprised seagull.
A few settlers welcome them, a child waves, a shepherd with a crook waits. Behind them half-timbered houses with thin smoke, and a green pasture with a new wooden fence on the hill.
Flat-colored voxels, no textures, soft shadows, tilt-shift miniature look, high-angle view like a city-building game. No text, no real flags.
```

Gdy wynik jest blisko: `Keep everything exactly the same, only change: ...`
