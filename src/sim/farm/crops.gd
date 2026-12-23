class_name Crops
extends RefCounted
## What can grow in a vegetable garden. Building.crop is what the player wants there, Building.planted what grows now and
## Building.previous what was harvested before. New plants on old soil give a little more; the same again gives as much as
## always (nothing is ever punished).

const MIXED := &"mixed"
const KINDS: Array[StringName] = [&"carrots", &"onions", &"beans", &"pumpkins", &"cabbages", &"turnips"]
## For the player to choose from.
const CHOICES: Array[StringName] = [MIXED, &"carrots", &"onions", &"beans", &"pumpkins", &"cabbages", &"turnips"]
## Of one harvest on 100 m²; what gives less is worth more in the port.
const YIELD: Dictionary[StringName, int] = {&"carrots": 150, &"onions": 135, &"beans": 125, &"pumpkins": 110, &"cabbages": 160, &"turnips": 175}
## More from a crop that was not there the last time (percent).
const FRESH := 15


static func fresh(b: Building) -> bool:
	return b.planted != MIXED and b.previous != &"" and b.previous != b.planted


## Goods of one harvest of what grows there, or of what will be planted.
static func harvest(b: Building) -> Dictionary[StringName, int]:
	var crop := b.planted if b.planted != &"" else b.crop
	var out: Dictionary[StringName, int] = {}
	if YIELD.has(crop):
		var percent := 100 + (FRESH if fresh(b) else 0)
		out[crop] = maxi(roundi(YIELD[crop] * b.cells.size() * percent / 10000.0), 1)
	else:
		for kind: StringName in KINDS:
			out[kind] = maxi(roundi(YIELD[kind] * b.cells.size() / 600.0), 1)
	return out
