class_name ShipDress
extends RefCounted
## What our own ships can be adorned with (assets/concepts/ships/ship_workshop_v01.jpg): paint, sails, a figurehead, a stern
## lantern, a pennant and a carved board at the stern. Only looks: no ship gets better or worse by them, so everybody paints
## as they like. Paid once in gold and goods. A dress says for each slot which one; a slot that is missing = as it left the yard.

const SLOTS: Array[StringName] = [&"paint", &"sails", &"figure", &"lantern", &"pennant", &"carving"]
const OPTIONS: Dictionary[StringName, Array] = {
	&"paint": [&"brown", &"navy", &"black", &"green", &"white", &"teal", &"plum", &"honey"],
	&"sails": [&"cream", &"blue_stripes", &"teal_stripes", &"sun", &"ship", &"anchor", &"chess", &"patches"],
	&"figure": [&"gull", &"mermaid", &"lion", &"dolphin", &"seahorse", &"bear", &"herring", &"unicorn", &"governor", &"spoon"],
	&"lantern": [&"iron", &"brass", &"slim", &"round", &"harbour", &"palace"],
	&"pennant": [&"band", &"cream_tail", &"wedge", &"fringe", &"tails", &"chess_tail"],
	&"carving": [&"sun_board", &"ship_board", &"horses_board", &"scrolls"]}
## Gold and goods for one of a slot; the lanterns cost more the more splendid they are.
const COSTS: Dictionary[StringName, Dictionary] = {
	&"paint": {&"gold": 4, &"wool": 2}, &"sails": {&"gold": 3, &"wool": 4}, &"figure": {&"gold": 6, &"wood": 3},
	&"lantern": {&"gold": 1, &"planks": 1}, &"pennant": {&"gold": 1, &"wool": 1}, &"carving": {&"gold": 4, &"planks": 2}}
## Paint and cloth for a big ship.
const BIG := 2
## Taken from the ravens: only for those who have won a battle for the king.
const TROPHY := &"spoon"


static func known(slot: StringName, option: StringName) -> bool:
	return option == &"" or OPTIONS.has(slot) and option in OPTIONS[slot]


## Going back to how the ship left the yard costs nothing.
static func price(slot: StringName, option: StringName, big: bool) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if option == &"":
		return out
	for good: StringName in COSTS[slot]:
		out[good] = int(COSTS[slot][good]) * (BIG if big and slot in [&"paint", &"sails"] else 1)
	if slot == &"lantern":
		out[&"gold"] += OPTIONS[slot].find(option)
	return out


## Slots in which one dress is not like the other.
static func changes(from: Dictionary[StringName, StringName], to: Dictionary[StringName, StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for slot: StringName in SLOTS:
		if from.get(slot, &"") != to.get(slot, &""):
			out.append(slot)
	return out


static func cost(from: Dictionary[StringName, StringName], to: Dictionary[StringName, StringName], big: bool) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for slot: StringName in changes(from, to):
		var one := price(slot, to.get(slot, &""), big)
		for good: StringName in one:
			out[good] = out.get(good, 0) + one[good]
	return out


## Without anything this game does not know.
static func clean(dress: Dictionary) -> Dictionary[StringName, StringName]:
	var out: Dictionary[StringName, StringName] = {}
	for key: Variant in dress:
		var slot := StringName(str(key))
		var option := StringName(str(dress[key]))
		if option != &"" and slot in SLOTS and known(slot, option):
			out[slot] = option
	return out
