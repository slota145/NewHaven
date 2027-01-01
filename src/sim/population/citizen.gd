class_name Citizen
extends RefCounted
## One person of the settlement (data only; the figure is drawn by the view).

enum Stage { CHILD, ADULT, ELDER }
## What a person does (see RoutineSystem). HOME and WORK are indoors, the rest outside.
## FISH: with a rod at the water. BOAT: with a rowing boat, or on the way to it. CATCH: bringing fish to the hut.
## UNLOAD: taking the fish out of the boat at the landing.
## ABOARD: on a ship in the harbour, about to go ashore. WATCH: at the harbour, looking at the ship or the sea.
## BRING: a woodcutter with the logs of a tree on the way to the hut.
## CREW: on board of a cutter, or on the way to it. LOAD: filling a basket from its hold.
## Hunters (Hunting): TRACK: on the way to or from the game. STALK: sneaking. AIM: kneeling with the bow. DRESS: getting the
## game ready to carry. GAME: carrying it to the lodge.
## FEAST: at the harvest festival (HarvestFeast) or on the way to it.
## SHOES: on the way to a new pair of shoes, or putting it on (ShoeSystem).
## COAT: the same with a winter coat; WARM: at the campfire, for the cold (CoatSystem).
## TEND: in the garden of the own house, or on the way to it (HomeGardens).
## ERRAND: something for the own house, from the store or to it (HomeComforts).
## TAVERN: in the harbour tavern in the evening, or on the way to it (TavernLife).
## BATH: at the bathhouse, or on the way to it (BathLife).
## LAMPS: lighting the lanterns of the harbour; MEND: a sea fisher at the nets on the quay (HarbourChores).
## SHOP: for fish to the market and home with it (FishMarket).
## WELCOME: the harbour master beside a ship that has just moored, or on the way to it (HarbourOffice).
## SCOUT: getting ready for the way, setting out or coming home; AWAY: beyond the region (Explorers).
## BEACH: looking for amber on the shore after a storm, or bringing it to a store (Amber).
## DIG: with a spade at a moat the player wanted, or with a mallet at its stakes (MoatSystem).
## ENGINE: at a gun or an engine of the castle, or on the way up there (EngineSystem).
## FOREST: felling or planting a tree the player wanted, on the way there, or bringing its wood to a store (Forestry).
## Gatherers (ForageSystem): PICK: at a plant or on the way to it. GATHER: carrying the basket to the hut; also a keeper of
## hens on the way to their crate and back with it (Poultry).
## PATROL: a guard on a round, on the way to the next stop or at it (NightWatch).
## PARK: sits on a bench in the park or walks about under its trees (ParkLife).
enum Act { HOME, WORK, BREAK, CHOP, STROLL, HAUL, ABOARD, WATCH, FISH, BOAT, CATCH, UNLOAD, BRING, CREW, LOAD, TRACK, STALK, AIM, DRESS, GAME, PICK, GATHER, FEAST, SHOES, COAT, WARM, REST, TEND, ERRAND, TAVERN, LAMPS, MEND, SHOP, WELCOME, SCOUT, AWAY, BEACH, LEAD, BATH, FOREST, PARK, PATROL, DIG, ENGINE, SOLDIER, GEAR }

var id: int
var given_name: String
var family_name: String
## Family name before marriage ("" = unchanged).
var maiden_name := ""
var female: bool
var birth_tick: int
var stage: Stage = Stage.CHILD
var mother_id := 0
var father_id := 0
var partner_id := 0
## The household this person lives in (parents' until they form a couple).
var household_id := 0
## Workplace building (from M6; 0 = none).
var workplace_id := 0
## Look of the figure (clothes, hair), picked once.
var appearance_seed := 0
## The activity, until when, in which cell and building (0 = none). While `walk` is set the person is on the
## way there.
var act: Act = Act.HOME
var until_tick := 0
var cell := -1
var building_id := 0
var walk: Walk
## Just arrived, carrying their belongings to the new home.
var bundle := false
## Fishers: what they have caught and not brought to the hut yet, since when they fish at this place (-1 = they do
## not), and ticks of fishing that were not enough for another fish.
var fish := 0
var fish_since := -1
var fish_effort := 0
## The tick when their shoes are worn out (0 = never had a new pair).
var shoes_until := 0
## The same for their winter coat, and until when the warmth of the fire lasts.
var coat_until := 0
## It is one of blue cloth.
var coat_blue := false
var warm_until := 0
## Until when they are in good spirits after an evening at a tavern (TavernLife).
var rested_until := 0
## What they fetch for their house (&"" = nothing) and how many of it they have in their arms already.
var errand := &""
var errand_n := 0
## Woodcutters: wood in their arms, not in the hut yet.
var wood := 0
## And the wood they have just brought (it counts already) and split at the hut until until_tick; for fishers the fish
## they gut and hang up.
var splits := 0
## Gatherers: the plant they go to or pick (cell, -1 = none), since when they pick it (-1 = on the way), and what is in
## the basket, not in the hut yet.
var plant := -1
var plant_since := -1
var basket := 0
var basket_good := &""


## Can be seen outside.
func outside() -> bool:
	return walk != null or act > Act.WORK and act != Act.AWAY


func full_name() -> String:
	return "%s %s" % [given_name, family_name]


func age_days(now: int) -> float:
	return float(now - birth_tick) / GameCalendar.MINUTES_PER_DAY


func to_dict() -> Dictionary:
	var d := {"id": id, "n": given_name, "f": family_name, "m": maiden_name, "fem": female, "born": birth_tick,
		"st": stage, "mo": mother_id, "fa": father_id, "pa": partner_id, "hh": household_id, "wp": workplace_id,
		"look": appearance_seed, "act": act, "until": until_tick, "cell": cell, "at": building_id,
		"walk": walk.to_dict() if walk else {}, "bundle": bundle, "fish": [fish, fish_since, fish_effort]}
	if wood:
		d["wood"] = wood
	if splits:
		d["splits"] = splits
	if shoes_until:
		d["shoes"] = shoes_until
	if coat_until:
		d["coat"] = coat_until
		if coat_blue:
			d["blue"] = true
	if warm_until:
		d["warm"] = warm_until
	if rested_until:
		d["rested"] = rested_until
	if errand != &"":
		d["errand"] = [errand, errand_n]
	if plant >= 0 or basket:
		d["forage"] = [plant, plant_since, basket, basket_good]
	return d


static func from_dict(d: Dictionary) -> Citizen:
	var c := Citizen.new()
	c.id = int(d["id"])
	c.given_name = String(d["n"])
	c.family_name = String(d["f"])
	c.maiden_name = String(d.get("m", ""))
	c.female = bool(d["fem"])
	c.birth_tick = int(d["born"])
	c.stage = int(d["st"]) as Stage
	c.mother_id = int(d.get("mo", 0))
	c.father_id = int(d.get("fa", 0))
	c.partner_id = int(d.get("pa", 0))
	c.household_id = int(d.get("hh", 0))
	c.workplace_id = int(d.get("wp", 0))
	c.appearance_seed = int(d.get("look", 0))
	c.act = int(d.get("act", 0)) as Act
	c.until_tick = int(d.get("until", 0))
	c.cell = int(d.get("cell", -1))
	c.building_id = int(d.get("at", 0))
	var fetched: Array = d.get("errand", [])
	if not fetched.is_empty():
		c.errand = StringName(fetched[0])
		c.errand_n = int(fetched[1])
	var on_way: Dictionary = d.get("walk", {})
	if not on_way.is_empty():
		c.walk = Walk.from_dict(on_way)
	c.bundle = bool(d.get("bundle", false))
	var caught: Array = d.get("fish", [0, -1, 0])
	c.fish = int(caught[0])
	c.fish_since = int(caught[1])
	c.fish_effort = int(caught[2])
	c.wood = int(d.get("wood", 0))
	c.splits = int(d.get("splits", 0))
	c.shoes_until = int(d.get("shoes", 0))
	c.coat_until = int(d.get("coat", 0))
	c.coat_blue = bool(d.get("blue", false))
	c.warm_until = int(d.get("warm", 0))
	c.rested_until = int(d.get("rested", 0))
	var forage: Array = d.get("forage", [-1, -1, 0, ""])
	c.plant = int(forage[0])
	c.plant_since = int(forage[1])
	c.basket = int(forage[2])
	c.basket_good = StringName(forage[3])
	return c
