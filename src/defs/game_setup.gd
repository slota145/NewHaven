class_name GameSetup
extends Resource
## How a new game starts (decision D18): the player tailors these on the "New game" screen (from M5b),
## or picks a ready set from res://data/setup/. Every starting value lives here, never hard-coded.
## The whole setup is saved with the game. More options join as their systems arrive.

const MAX_FAMILIES := 20
const MAX_CHILDREN_PER_FAMILY := 3
const MAX_GOODS := 999
const REGION_SIZES: Array[int] = [128, 192, 256, 512, 1024]
## The character of the land the settlers sail to: ordinary, full of rocks, of lakes, of islands, of woods.
const LANDS: Array[StringName] = [&"plain", &"stony", &"lakes", &"islands", &"woods"]
const MAX_SEED := 999999
const NOWHERE := -999999

@export var display_name: String
@export_multiline var description: String
@export var settlement_name: String = "Nowa Przystań"
## 0 = a random seed when the game starts.
@export var world_seed: int = 0
## Side of the region in metres.
@export var region_size: int = 128
## One of LANDS.
@export var land: StringName = &"plain"
## Goods in the settlement's stock at the start.
@export var starting_goods: Dictionary[StringName, int] = {}
## Settlers at the start: couples (each with its own family) and children spread among them.
@export var starting_families: int = 3
@export var starting_children: int = 2
## Construction time multiplier (0.5 = twice as fast).
@export var build_time_multiplier: float = 1.0
## Growing up, ageing and the time between births (0.5 = twice as fast).
@export var growth_time_multiplier: float = 1.0
## Real length of a game day (2 = twice as long, a calmer game).
@export var day_length_multiplier: float = 1.0
## Free mode: buildings cost nothing.
@export var free_building := false

## Set for a settlement founded from another one: its place on the coast (sites have numbers below 0, too), the version of the land, the tick
## of the landing, and the place of the first settlement of this game (NOWHERE = this one is the first).
var site := NOWHERE
var land_version := 0
var founded := 0
var first_site := NOWHERE


## The balance of this game: a copy of the common one with this setup's speeds applied.
func apply_to(base: BalanceConfig) -> BalanceConfig:
	var b := base.duplicate() as BalanceConfig
	b.day_real_seconds = base.day_real_seconds * day_length_multiplier
	b.childhood_days = maxi(1, roundi(base.childhood_days * growth_time_multiplier))
	b.adulthood_days = maxi(1, roundi(base.adulthood_days * growth_time_multiplier))
	b.birth_gap_days = maxi(1, roundi(base.birth_gap_days * growth_time_multiplier))
	b.birth_chance = minf(1.0, base.birth_chance / growth_time_multiplier)
	return b


## A seed typed by the player: a number is used as it is, any other text gives its own seed.
static func seed_from_text(text: String) -> int:
	var t := text.strip_edges()
	if t.is_valid_int() and t.to_int() >= 1 and t.to_int() <= MAX_SEED:
		return t.to_int()
	return 0 if t.is_empty() else absi(hash(t)) % MAX_SEED + 1


func to_dict() -> Dictionary:
	return {"name": settlement_name, "seed": world_seed, "size": region_size, "land": String(land), "goods": starting_goods,
		"families": starting_families, "children": starting_children, "build": build_time_multiplier,
		"growth": growth_time_multiplier, "day": day_length_multiplier, "free": free_building}.merged({} if founded == 0 else {"site": site, "version": land_version, "founded": founded, "first": first_site})


static func from_dict(d: Dictionary) -> GameSetup:
	var s := GameSetup.new()
	s.settlement_name = String(d.get("name", s.settlement_name))
	s.world_seed = int(d.get("seed", 0))
	s.region_size = int(d.get("size", s.region_size))
	s.land = StringName(d.get("land", "plain"))
	var goods: Dictionary = d.get("goods", {})
	for good: Variant in goods:
		s.starting_goods[StringName(good)] = int(goods[good])
	s.starting_families = int(d.get("families", s.starting_families))
	s.starting_children = int(d.get("children", s.starting_children))
	s.build_time_multiplier = maxf(0.01, float(d.get("build", 1.0)))
	s.growth_time_multiplier = maxf(0.01, float(d.get("growth", 1.0)))
	s.day_length_multiplier = maxf(0.01, float(d.get("day", 1.0)))
	s.free_building = bool(d.get("free", false))
	s.site = int(d.get("site", NOWHERE))
	s.land_version = int(d.get("version", 0))
	s.founded = int(d.get("founded", 0))
	s.first_site = int(d.get("first", NOWHERE))
	return s
