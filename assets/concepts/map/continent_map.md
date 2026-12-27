# Mapa kontynentu: prompty do Gemini (2026-12-27)

**Obrazy (od autora, 2026-12-27):** `map_v01`, `map_symbols_v01`, `map_lands_v01`, `map_choose_v01`, `map_zoom_v01` (.jpg). Na mapie flagi obcych statków są czerwone: w grze bez czerwieni na naszych.

Mapa jak u kartografa: pergamin, tusz i akwarela. Czego nikt jeszcze nie widział, tego nie narysowano. Linie brzegowe, góry i lasy
rysuje sama gra (kontynent wynika z ziarna), więc z obrazów bierzemy styl oraz wycinamy symbole, różę wiatrów i ramę.
Napisy dodaje gra własną czcionką: na obrazach mają być puste wstęgi. Do 1 załącz `ui` (deski, pergamin) i naszą flagę; do 2, 3 i 4 także gotowy
obraz z promptu 1; do 5 obraz 1 i dowolny zrzut osady z gry.

## 1. Cała mapa
```
A hand-drawn cartographer's map of a fictional, only partly explored continent, for the map screen of a cozy voxel city-building game set in a fictional mix of the late Middle Ages and the age of sail. Seen straight from above, flat, filling the whole image, landscape format 16:9. Match the warm wood, parchment and gold of the attached user interface.
Old warm parchment, brown ink lines and soft watercolor washes. The continent must be invented: it must not resemble any real country, coast or continent.
The explored part lies in the lower left: a jagged coast with several bays, headlands and small islands, a river with two branches, a lake, rolling hills, a mountain range with snowy tops, leafy and conifer woods drawn as small groups of trees, a marsh with reeds. Shallow sea along the coast is a pale turquoise wash with fine hatching lines, the deep sea only a hint of blue-grey with a few ink waves.
Towards the upper right the drawing fades out: first faint pencil sketches and dotted guesses of a coast, then soft swirls of painted mist, then empty, clean parchment. The unknown is unpainted paper, never black.
On the map: one small harbour town drawn as a tiny ink-and-watercolor picture of a few red-roofed houses, a windmill, a quay and a moored ship, with a small deep blue flag with a golden border; one tiny camp of three tents further inland; a dotted line of a scouts' trail with a small walking figure at its end; a dashed sea route with a little sailing ship; empty ribbon banners for names, with NO letters on them.
In one corner a large compass rose in deep blue and gold, in another a playful sea serpent who looks more curious than dangerous, an empty title cartouche with a rope border, a thin decorated frame around the edge with alternating brown and cream scale bars. Two gulls drawn in ink.
No text, no letters, no numbers anywhere, no user interface buttons, no hands, no table.
```

## 2. Symbole do wycięcia
```
Sprite sheet of small map symbols for the hand-drawn parchment map from the attached image: same brown ink lines, same soft watercolor washes, same warm palette. Every symbol stands alone with wide empty space around it, on a perfectly plain pure white background, no shadows, no paper texture behind them, no frames, no text, no letters. All drawn from the same slightly raised side view, the same line thickness and the same light from the upper left. Clear and readable even at 64 pixels.
Row 1, our settlements from small to big: a camp of three tents with a campfire; a hamlet of three thatched houses; a village with a windmill; a harbour town with red roofs, a quay and a moored ship; a big harbour town with a lighthouse, a church tower and three ships. Each with a small deep blue flag with a golden border and no red on it.
Row 2, places of others and wonders: a foreign trading port with a cream and green flag; a lonely lighthouse on a rock; an old ruined tower with ivy; a stone circle on a hill; a waterfall; a giant ancient tree; a hot spring with steam.
Row 3, ships and travellers: a small cog; a caravel; a two-masted brig; a big galleon; a small survey boat with a man looking through a spyglass; two scouts with backpacks and walking sticks; the same two scouts asleep by a tiny tent; a pack donkey with rolled maps who has refused to walk any further.
Row 4, dangers and jokes of the mapmaker: a curious sea serpent with three humps; a whale blowing water; a whirlpool; a reef with a broken mast; a storm cloud blowing with puffed cheeks; an ink blot with small cat paw prints leading away from it; a question mark drawn as a curl of mist.
Row 5, pieces of the map itself: a large compass rose in deep blue and gold; an empty title cartouche with a rope border; three empty name ribbons, short, medium and long; a straight piece and a corner piece of the decorated frame with brown and cream scale bars; a golden pin with a deep blue head; a round wax seal in deep blue with a crowned ship.
```

## 3. Krainy: jak rysować ląd, wodę i mgłę
```
Style sheet for the terrain of the hand-drawn parchment map from the attached image, same ink, watercolor and palette. Eight equal square samples in two rows of four, each seen straight from above like a part of a map, separated by white gaps, no text, no letters.
Row 1: (1) meadows with small ink tufts of grass and a few single trees; (2) a big leafy forest made of many small rounded tree symbols, thick in the middle and loose at its edge; (3) a conifer forest climbing the foot of hills; (4) a mountain range with shaded sides and snowy tops, with one pass between them.
Row 2: (5) a coast with a sandy bay, a rocky headland and two islets: pale turquoise shallows, three thin lines following the shore, then open sea; (6) a river that runs from the hills through a lake to the sea, with a delta and a marsh of reeds; (7) the same coast in winter: white washes of snow, bare trees, thin ice at the shore; (8) the edge of the known world: on the left a finished drawing of a coast and a wood, in the middle only pencil lines and a dotted guess, then rolling painted mist, on the right clean empty parchment.
The transitions must be soft, so that a game can draw any shape of land in this style. The unknown is always light paper, never black.
```

## 4. Wybór miejsca na osadę
```
Concept of a "choose where to settle" screen for the cozy voxel city-building game from the attached images, landscape 16:9. The hand-drawn parchment map from the attached image lies on a ship's cabin table made of warm dark wood, seen almost straight from above, and fills about three quarters of the picture.
On the map five possible places on the coast are marked with small golden pins with deep blue heads; the chosen one is bigger, glows softly and has a drawn square around it, inside which the coast, a river mouth and a wood are painted in more detail than the rest.
On the right a tall parchment card with a golden edge shows the chosen place: at the top a small painted view of its bay, under it five simple round icons in a column, each with an empty line of parchment beside it: a tree, a rock, a fish, a wheat ear and an anchor. At the bottom one big empty wooden button with a golden frame and one smaller plain one.
Around the map on the table: a brass spyglass, a pair of compasses, an inkwell with a quill, a burning candle in a lantern, a mug, a half-eaten biscuit and a gull at the open window that is clearly planning to steal it.
Warm evening light, cozy and inviting. No text, no letters, no numbers, no people.
```

## 5. Oddalenie: osada zamienia się w rysunek
```
A concept in four equal panels side by side, showing how the camera of a cozy voxel city-building game rises from a town to the map of the continent. Match the voxel style of the attached game screenshot and the parchment style of the attached map.
Panel 1: the voxel harbour town from high above: red roofs, fields, a quay with ships, a wood and a river, in full colors, every voxel a single flat color.
Panel 2: much higher: the whole coast with the town now small; the colors turn softer and paler, thin brown ink lines begin to appear along the shore, the river and the edges of the woods, a first hint of paper grain on the sea.
Panel 3: higher still: the land is now half voxels and half watercolor; the woods turn into small drawn tree symbols, the town into a tiny ink drawing, white mist drifts in from the edges.
Panel 4: the finished parchment map: the same coast, river and wood in exactly the same places, now as an ink and watercolor drawing, the town a small symbol with a deep blue flag with a golden border, around it painted mist and empty paper.
The shape and position of the coast must be the same in all four panels, only smaller each time. No text, no letters, no user interface.
```
