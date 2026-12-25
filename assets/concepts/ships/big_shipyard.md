# Galeon, duża stocznia i dwa małe statki: prompty do Gemini

Zamówienie autora z 2026-12-25. Najpierw 1, 4 i 5: gotowe obrazki dołączaj do dalszych promptów. Najważniejsze są 1–6; 7 i 8 to dodatki.
Etapy budowy brygu i małych statków zrobimy w grze według tych samych zasad (`ships/cutter_stages_v01` i prompt 3).

| Prompt | Dołącz | Plik |
|---|---|---|
| 1. Galeon | `ships/brig_sheet_v01.jpg`, `style/ship_sheet_v01.jpg`, `style/flags_v01.jpg` | `ships/galleon_sheet_v01` |
| 2. Detale galeonu | galeon z 1, `ships/brig_details_v01.jpg` | `ships/galleon_details_v01` |
| 3. Etapy budowy galeonu | galeon z 1, `ships/cutter_stages_v01.jpg` | `ships/galleon_stages_v01` |
| 4. Duża stocznia | galeon z 1, `port/shipyard_quay_v01.jpg` | `port/shipyard_big_v01` |
| 5. Koga | `ships/cutter_sheet_v01.jpg`, `style/flags_v01.jpg` | `ships/cog_sheet_v01` |
| 6. Karawelka pocztowa | `ships/cutter_sheet_v01.jpg`, `style/flags_v01.jpg` | `ships/caravel_sheet_v01` |
| 7. Praca w dużej stoczni | stocznia z 4, `people/shipwright_poses_v01.jpg` | `people/big_shipyard_poses_v01` |
| 8. Wodowanie galeonu | galeon z 1, stocznia z 4, `ships/launch_v01.jpg` | `ships/galleon_launch_v01` |

## 1. Galeon: główny arkusz

```
Voxel art reference sheet of a large three-masted merchant galleon, for a cozy voxel city-building game set in a fictional mix of the late Middle Ages and the age of sail.
Match the art style, voxel size and palette of the attached two-masted brig: this is its big, proud sister, clearly from the same kingdom. The attached three-masted ship shows only the size and the level of detail; do not copy its flags or its flat stern.
Hull 30 m long, 8 m wide, main deck 3 m above the waterline, 3.5 m of hull below the waterline, main mast 24 m above the deck (1 voxel = 10 cm). Every voxel is a single flat color, no textures, no gradients.
Typical galleon shape: round full belly, hull narrowing towards the top, a tall stepped stern castle with two decks, a lower forecastle, a long beak under the bowsprit.
Warm brown wooden hull, two deep navy stripes with golden trim, dark tarred bottom, pale wooden decks. Richly carved golden stern with two rows of lit cabin windows, a small balcony and three big lanterns. Figurehead: a golden sea horse. No cannons, no gun ports.
Three masts: fore and main mast with two square sails each and a crow's nest, the mizzen mast with one triangular lateen sail; a small square sail under the bowsprit. Cream sails, on the big main sail a large simple golden sun.
Two large cargo hatches with gratings, a ship's wheel, a wooden capstan, two rowing boats on the deck. Keep the rigging simple: few, thick ropes.
Flags: deep blue field, golden border, a golden crowned sailing ship and a golden sun (fictional). No red on the flags.
Show the same ship in exactly the same proportions, orthographic: side view, front view, back view, top view, plus one 3/4 view.
Row 1: sails unfurled. Row 2: sails furled on the yards. Row 3: separate parts: hull only, each of the three masts with its yards, the sails, the rudder, the lanterns, the flags.
Mark the waterline with a thin line on the side view. Plain light grey background, even soft lighting, no shadows on the background, no text.
```

## 2. Detale galeonu

```
Voxel art detail sheet of the three-masted galleon from the attached reference sheet, same ship, same style and colors. The attached detail sheet of the smaller brig shows the layout. Every voxel a single flat color, 1 voxel = 10 cm, plain light grey background, even soft lighting, no text.
Show as separate items:
1. the whole deck from above with sails furled, one cargo hatch open with crates, barrels and sacks inside; 2. the carved golden stern by day, straight from behind; 3. the same stern at night with lit windows and three glowing lanterns;
4. the bow with the beak, the golden sea horse figurehead and the anchor; 5. the stepped stern castle in 3/4 view: stairs, railings, ship's wheel, cabin doors; 6. the crow's nest with a sailor and a telescope; 7. the capstan with four sailors pushing the bars;
8. a cargo net with crates hanging from a yard used as a crane; 9. a wide wooden gangplank with rope railings.
Then the same ship three times as small side views, showing how the player can paint it: hull stripes in navy, in deep green, in dark red; sails plain cream, cream with a golden sun, cream with wide pale blue stripes.
```

## 3. Etapy budowy galeonu

```
Voxel art construction stage sheet of the three-masted galleon from the attached reference sheet: the same ship, same size, same proportions and same camera angle in every picture. The attached construction sheet of a small cutter shows the style and the idea.
The ship stands on a long wide wooden slipway: heavy parallel beams, a row of keel blocks, side props under the hull.
Ten stages in two rows, each as a 3/4 view:
1. empty slipway with keel blocks; 2. the long keel with the curved stem and the tall sternpost; 3. a third of the ribs standing; 4. all ribs, tied together by thin battens, the stern frame visible;
5. planks cover the lower third of the hull; 6. planks up to the main deck, deck beams visible from above; 7. the main deck laid, frames of the stern castle and the forecastle standing; 8. castles planked, windows in place, bottom painted with dark tar, navy stripes;
9. golden carvings, lanterns and railings added, the three lower masts standing; 10. all masts, yards and furled sails in place, props removed, flags raised, ready to be launched.
Wooden scaffolding with two levels and ladders stands on both sides from stage 3 to stage 8.
Below them: the same ten stages once more as small orthographic side views on one line.
Every voxel a single flat color, 1 voxel = 10 cm, no textures. Plain light grey background, even soft lighting, no shadows on the background, no people, no text.
```

## 4. Duża stocznia

```
Voxel art reference sheet of a large royal shipyard for a cozy voxel city-building game, in exactly the same style as the attached small shipyard: the same stone quay, the same timber, the same tools, only much bigger and richer. Everything built from cubic voxels, 1 voxel = 10 cm, each voxel a single flat color, no outlines, no textures.
About 28 m wide along the shore and 38 m deep, on a stone quay with walls reaching down into deep water, open to the water on one short side.
In the middle a long wide stone and timber slipway runs straight from the land down into the water and ends below the surface; it is empty and long enough for a 30 m ship, and a 20 m ship fits on it too.
The buildings do not form a plain rectangle:
- on the left a long L-shaped timber hall on stone foundations with a steep plank roof, open towards the slipway: workbenches, a saw pit with a two-man saw, racks with curved ribs, a loft with big windows where the ship plans are drawn on the floor;
- behind the slipway a round-ended sail and rope loft with rolled cream sails and coils of thick rope;
- on the right a small smithy with a chimney for nails and anchors, a brick tar furnace with two cauldrons, a long steam box, stacks of planks and logs, a mast pond: a narrow basin where long masts float.
A big wooden treadwheel crane with a small roof, tall enough to set a mast, stands beside the slipway. A small harbour master's balcony with a navy flag and a bell looks over the yard. Lanterns on posts, barrels, wood shavings on the ground.
Row 1: orthographic front view from the water, side view with a cross-section of the quay, the waterline and the sea bed, back view, top view.
Row 2: a big 3/4 view with the empty slipway, and the same 3/4 view with the half-built galleon from the attached sheet standing on it between scaffolding.
Row 3: separate items: slipway, treadwheel crane, saw pit, smithy, tar furnace, steam box, rib rack, mast pond with two masts, two-level scaffolding, props, the bell.
Plain light grey background, even soft lighting, no shadows on the background, no people, no text.
```

## 5. Koga: mały statek kupiecki

```
Voxel art reference sheet of a small medieval trading cog, for a cozy voxel city-building game. Match the art style, voxel size and palette of the attached fishing cutter: it is built in the same small shipyard, but has a clearly different silhouette.
Hull 12 m long, 4.2 m wide, deck 1.4 m above the waterline, 1.3 m of hull below the waterline, one thick mast 10 m above the deck in the middle of the ship (1 voxel = 10 cm). Every voxel is a single flat color, no textures, no gradients.
Short, round and chubby like a walnut shell: high curved bow and stern, overlapping hull planks, dark tarred bottom, one muted green stripe with thin golden trim, pale wooden deck.
One big almost square cream sail with two wide muted green stripes on a single yard. A small wooden platform with low battlement-like railings at the stern, the tiller below it. A small crow's nest like a barrel.
On the deck: a big open cargo hold in the middle with crates, barrels and sacks, a small hand crane, one lantern, a water barrel. No cannons.
A small deep blue pennant with a golden sun on the mast (fictional).
Show the same ship in exactly the same proportions, orthographic: side view, front view, back view, top view, plus one 3/4 view.
Row 1: sail unfurled. Row 2: sail furled on the yard. Row 3: separate parts: hull only, mast with yard, sail, stern platform, rudder; then the cargo hold empty, half full and full.
Mark the waterline with a thin line on the side view. Plain light grey background, even soft lighting, no shadows on the background, no text.
```

## 6. Karawelka pocztowa: mały szybki statek

```
Voxel art reference sheet of a small fast mail caravel, for a cozy voxel city-building game. Match the art style, voxel size and palette of the attached fishing cutter: it is built in the same small shipyard, but looks light, slim and quick.
Hull 12 m long, 3.4 m wide, deck 1.1 m above the waterline, 1.2 m of hull below the waterline, two masts: main mast 9 m, a shorter mizzen mast 6.5 m above the deck (1 voxel = 10 cm). Every voxel is a single flat color, no textures, no gradients.
Slim elegant wooden hull with a long low bow and a gently raised stern, light honey brown planks, dark tarred bottom, one bright navy stripe with thin golden trim, pale wooden deck.
Two large triangular lateen sails on long slanted yards, cream with a small golden sealed letter on the bigger one. A long thin navy pennant streaming from the main mast.
On the deck: a tiny stern cabin with one lit window, a brass-bound letter chest in front of it, a wooden post box, a rolled map on a small table, a telescope on a stand, one lantern, a coop with two homing pigeons. No cannons.
Figurehead: a small golden swallow.
Show the same ship in exactly the same proportions, orthographic: side view, front view, back view, top view, plus one 3/4 view.
Row 1: sails unfurled. Row 2: sails furled along the slanted yards. Row 3: separate parts: hull only, both masts with yards, both sails, rudder, letter chest, pigeon coop.
Mark the waterline with a thin line on the side view. Plain light grey background, even soft lighting, no shadows on the background, no text.
```

## 7. Dodatek: praca w dużej stoczni

```
Voxel art animation key pose sheet, in exactly the same style, voxel size, proportions and shipwright clothes as the attached sheet. Characters have bending elbows, knees and waist. Side view, each row is one movement in five steps from left to right, evenly spaced, feet on one line.
Row 1: two people walking inside the big treadwheel of the crane, the wheel turns, a mast rises on the rope.
Row 2: two-man saw in the saw pit: one person stands on the log above, one below in the pit.
Row 3: a blacksmith with a leather apron hammering a glowing nail on an anvil.
Row 4: a sailmaker sitting on a bench, sewing a big cream sail across the knees.
Row 5: a rope maker walking backwards while twisting a thick rope.
Row 6: a wood carver with hammer and chisel working on the golden sea horse figurehead.
Row 7: a master shipwright unrolling a big plan, pointing at the ship, scratching the head, turning the plan the right way up.
Flat-colored voxels, no textures, no motion blur. Plain light grey background, even soft lighting, no text, no arrows.
```

## 8. Dodatek: wodowanie galeonu

```
Cozy voxel art scene: the launch of the first galleon of a small colony, sunny late afternoon, warm golden light. The large three-masted galleon from the attached reference sheet slides stern first down the slipway of the attached large shipyard into deep blue water, a huge white splash and foam around the hull, small waves rock the fishing boats nearby.
Shipwrights with sledgehammers step back, the master shipwright holds on to a very wrong-way-up plan, a sailor on the deck waves a hat, the bell on the balcony rings.
About fifteen villagers watch from the quay in loose small groups, children in front; one man in the first row is completely wet. The rest of the settlement keeps working in the background.
Colorful little pennants on ropes between the masts and the hall, seagulls circling above the masts.
Timber-framed houses behind, flat-colored voxels, no textures, soft shadows, tilt-shift miniature look, high-angle view like a city-building game. No text, no real-world flags.
```

Gdy wynik jest blisko: `Keep everything exactly the same, only change: ...`
