# Mała stocznia i kuter rybacki: prompty do Gemini

Kolejność ma znaczenie: najpierw prompt 1, potem jego gotowy obrazek dołączaj do wszystkich następnych.
Najważniejsze są 1, 2 i 3; bez nich nie zaczynamy modeli. 4 to ruch, 5 nastrój, 6 bonus na rybaków morskich.

| Prompt | Dołącz | Plik |
|---|---|---|
| 1. Kuter | `ships/brig_sheet_v01.jpg` | `ships/cutter_sheet_v01` |
| 2. Etapy budowy | kuter z promptu 1 | `ships/cutter_stages_v01` |
| 3. Mała stocznia | kuter, `port/buildings_v01.jpg`, `buildings/sawmill_v01.jpg` | `port/shipyard_v01` |
| 4. Praca szkutników | `people/settlers_v01.jpg`, `people/clothes_future_v01.jpg` | `people/shipwright_poses_v01` |
| 5. Wodowanie | kuter, stocznia, `style/village_summer_v01.jpg` | `ships/launch_v01` |
| 6. Rybacy morscy | kuter, `people/clothes_future_v01.jpg` | `ships/cutter_fishing_v01` |

Obrazki są gotowe (2026-12-23). Stocznia wyszła w dwóch plikach: `port/shipyard_beach_v01` (plaża)
i `port/shipyard_quay_v01` (kamienne nabrzeże); w grze są oba warianty.

## 1. Kuter rybacki: główny arkusz

```
Voxel art reference sheet of a small single-masted fishing cutter, for a cozy voxel city-building game.
Match the art style and palette of the attached ship sheet, but this is a small, sturdy, humble working boat built by the settlers themselves.
Hull 11 m long, 3.6 m wide, deck 1 m above the waterline, 1.2 m of hull below the waterline, one mast 9 m above the deck, short bowsprit
(1 voxel = 10 cm). Every voxel is a single flat color, no textures, no gradients.
Rounded warm brown wooden hull with clearly visible planks, dark tarred bottom, one faded blue stripe, pale wooden deck.
One big cream gaff mainsail with a boom, one small triangular jib, few thick ropes, a small plain deep blue pennant on the mast.
On the deck: an open fish hold in the middle, a low small cabin, a tiller at the stern, a wooden hand winch for the net, one lantern. No cannons.
Show the same boat in exactly the same proportions, orthographic: side view, front view, back view, top view, plus one 3/4 view.
Row 1: sails unfurled. Row 2: sails furled along the boom. Row 3: separate parts: hull only, mast with boom and gaff, mainsail, jib, rudder.
Mark the waterline with a thin line on the side view.
Plain light grey background, even soft lighting, no shadows on the background, no text.
```

## 2. Etapy budowy (najważniejszy dla animacji)

```
Voxel art construction stage sheet of the fishing cutter from the attached reference sheet: the same boat, same size, same proportions and same camera angle in every picture.
The boat stands on a wooden slipway: two long parallel beams with wooden blocks and side props under the hull.
Eight stages in two rows, each as a 3/4 view:
1. empty slipway with keel blocks; 2. the keel with the curved stem and the straight sternpost; 3. half of the ribs standing on the keel;
4. all ribs, tied together by thin wooden battens; 5. planks cover the lower half of the hull, ribs still visible above;
6. hull fully planked, pale fresh wood, deck beams visible from above; 7. deck, cabin and hold finished, bottom painted with dark tar, blue stripe;
8. mast, boom and furled sails in place, props removed, ready to be launched.
Below them: the same eight stages once more as small orthographic side views on one line.
Low scaffolding stands beside the hull from stage 3 to stage 7. Everything built from cubic voxels, 1 voxel = 10 cm, each voxel a single flat color, no textures.
Plain light grey background, even soft lighting, no shadows on the background, no people, no text.
```

## 3. Mała stocznia

```
Voxel art reference sheet of a small shipyard for a cozy voxel city-building game, in exactly the same style as the attached images. Everything built from cubic voxels, 1 voxel = 10 cm, each voxel a single flat color, no outlines, no textures.
About 16 m wide along the shore and 14 m deep, on a gently sloping sandy shore, open to the water on one side.
A long wooden slipway in the middle runs straight from the land down into the water, ending below the surface; it is empty and long enough for an 11 m boat.
On one side an open timber shed with a plank roof on posts: workbenches, hanging tools, a wooden rack of curved ribs, coils of rope, a rolled cream sail.
On the other side: a stack of planks, a pile of logs, a sawhorse, a small brick furnace with a black tar cauldron, a long steam box for bending planks, a barrel, wood shavings on the ground.
A simple wooden crane with a hand winch for lifting the mast.
Row 1: orthographic front view from the water, side view with a cross-section of the shore, the waterline and the sea bed, back view, top view.
Row 2: a big 3/4 view with the empty slipway, and the same 3/4 view with the half-built cutter standing on it.
Row 3: separate items: slipway, crane, tar furnace, steam box, workbench, rib rack, scaffolding, props.
Plain light grey background, even soft lighting, no shadows on the background, no people, no text.
```

## 4. Praca szkutników: klatki ruchu

```
Voxel art animation key pose sheet, in exactly the same style, voxel size and proportions as the attached settlers sheet; the clothes of the shipwright as in the attached clothes sheet. Characters have bending elbows, knees and waist. Side view, each row is one movement in five steps from left to right, evenly spaced, feet on one line.
Row 1: shipwright shaping a beam with an adze, standing over it: lift, swing down between the feet, wood chips fly.
Row 2: hammering a plank to the hull with a big wooden mallet at chest height.
Row 3: caulking a seam: kneeling, caulking iron in the left hand, mallet in the right hand.
Row 4: painting the hull with tar using a long brush, dipping it in a bucket.
Row 5: two people carrying a long plank together on their shoulders, walking.
Row 6: turning the crank of a hand winch.
Row 7: knocking a prop out from under the hull with a sledgehammer, then stepping back.
Flat-colored voxels, no textures, no motion blur. Plain light grey background, even soft lighting, no text, no arrows.
```

## 5. Wodowanie: scena nastroju

```
Cozy voxel art scene: launching day in a small medieval-colonial settlement, sunny late afternoon, warm golden light. The new fishing cutter from the attached reference sheet slides down the slipway of the attached shipyard into clear turquoise water, stern first, a big white splash and foam around the hull.
Two shipwrights with sledgehammers step back from the slipway, one shipwright stands proudly on the deck.
A small group of about twelve villagers watches from the shore and the wooden pier: children in front, an old man with a stick, somebody waving a hat, a family. In the background the rest of the village keeps working normally: a farmer in the field, a porter with crates.
Colorful little pennants on a rope between the mast and the shed, seagulls circling above the mast.
Timber-framed houses behind, flat-colored voxels, no textures, soft shadows, tilt-shift miniature look, high-angle view like a city-building game. No text, no real-world flags.
```

## 6. Bonus: rybacy morscy przy pracy

```
Voxel art detail sheet of the fishing cutter from the attached reference sheet at work, same boat, same style and colors; fishermen in yellow oilskins as in the attached clothes sheet.
Row 1, 3/4 views on turquoise water: 1. the net is thrown over the side, cork floats on the water; 2. the boat sails slowly, a half circle of floats behind it;
3. two fishermen turn the winch and pull the net on board, full of shiny silver fish; 4. the fish pour out of the net into the open hold; 5. the boat moored at a wooden pier, fish carried ashore in baskets, seagulls all around.
Row 2, separate items: net spread flat, net hanging full of fish, net folded on the deck, row of cork floats, wicker basket empty and full, fish hold empty, half full and full, wooden drying rack with nets.
Row 3: four kinds of sea fish, side view: herring, cod, mackerel, flounder.
1 voxel = 10 cm for the boat, smaller voxels for people and fish, each voxel a single flat color, no textures. Plain light grey background, even soft lighting, no text.
```

Gdy wynik jest blisko: `Keep everything exactly the same, only change: ...`
