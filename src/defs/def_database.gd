extends Node
## All game definitions (autoload "DefDatabase"), loaded once at start from res://data/.
## Read-only during the game. The simulation looks definitions up by id (StringName), never by file path.
## validate() lists every problem at start, so a broken reference shows up at once, not hours into a game.

const GOODS_DIR := "res://data/goods"
const TERRAIN_DIR := "res://data/terrain"
const BUILDINGS_DIR := "res://data/buildings"
const SETUP_DIR := "res://data/setup"
const LETTERS_DIR := "res://data/letters"
const PRIVILEGES_DIR := "res://data/privileges"
const SHIPS_DIR := "res://data/ships"
const MERCHANTS_DIR := "res://data/merchants"
const COMMISSIONS_DIR := "res://data/commissions"
const NAMES_PATH := "res://data/names/names_default.tres"
const BALANCE_PATH := "res://data/balance/balance_default.tres"

var goods: Dictionary[StringName, GoodDef] = {}
var balance: BalanceConfig
var terrains: Dictionary[StringName, TerrainDef] = {}
var buildings: Dictionary[StringName, BuildingDef] = {}
## Ready-made game setups by file name (normal, peaceful, sandbox).
var setups: Dictionary[StringName, GameSetup] = {}
var names: NameList
## Requests of the Old the continent.
var letters: Dictionary[StringName, LetterDef] = {}
## Pages of the royal book (PrivilegeDef).
var privileges: Dictionary[StringName, PrivilegeDef] = {}
## Ships our own yards build.
var ships: Dictionary[StringName, ShipDef] = {}
## Merchants from far away who call at our harbour.
var merchants: Dictionary[StringName, MerchantDef] = {}
## What the king wants on the open sea.
var commissions: Dictionary[StringName, CommissionDef] = {}
## Problems found while loading (empty when all is fine).
var errors: Array[String] = []


func _ready() -> void:
	load_all()
	for e: String in errors:
		push_error("DefDatabase: " + e)


func load_all() -> void:
	goods.clear()
	errors.clear()
	balance = load(BALANCE_PATH) as BalanceConfig if ResourceLoader.exists(BALANCE_PATH) else null
	if balance == null:
		errors.append("no balance config at %s" % BALANCE_PATH)
		balance = BalanceConfig.new()  # defaults keep the game running
	for def: Resource in load_dir(GOODS_DIR):
		add_good(def as GoodDef)
	if goods.is_empty():
		errors.append("no goods found in %s" % GOODS_DIR)
	terrains.clear()
	buildings.clear()
	for def: Resource in load_dir(BUILDINGS_DIR):
		var b := def as BuildingDef
		if b == null or b.id == &"" or buildings.has(b.id):
			errors.append("bad or duplicate building in %s" % BUILDINGS_DIR)
			continue
		buildings[b.id] = b
		for good: StringName in b.build_cost:
			if not goods.has(good):
				errors.append("building %s costs an unknown good %s" % [b.id, good])
		for good: StringName in b.recipe_inputs.keys() + b.recipe_outputs.keys() + b.second_inputs.keys() + b.second_outputs.keys() + b.third_inputs.keys() + b.third_outputs.keys():
			if not goods.has(good):
				errors.append("building %s uses an unknown good %s in its recipe" % [b.id, good])
		if b.harvest != &"" and b.harvest not in [&"tree", &"fish", &"sea_fish", &"game", &"forage", &"hens", &"sheep", &"pigs", &"cows", &"horses", &"bees", &"salt"]:
			errors.append("building %s harvests an unknown thing %s" % [b.id, b.harvest])
		if b.harvest != &"" and b.harvest not in [&"sea_fish", &"sheep", &"pigs", &"cows", &"horses", &"bees"] and b.work_radius < 1:
			errors.append("building %s harvests without a work radius" % b.id)
		if b.land != &"" and b.land not in GameSetup.LANDS:
			errors.append("building %s stands in an unknown land %s" % [b.id, b.land])
		if b.footprint.x < 1 or b.footprint.y < 1:
			errors.append("building %s has an empty footprint" % b.id)
	letters.clear()
	for def: Resource in load_dir(LETTERS_DIR):
		var l := def as LetterDef
		if l == null or l.id == &"" or letters.has(l.id) or l.wants.is_empty() or l.reward.is_empty() and l.families == 0:
			errors.append("bad or duplicate letter in %s" % LETTERS_DIR)
			continue
		letters[l.id] = l
		for good: StringName in l.wants.keys() + l.reward.keys():
			if not goods.has(good):
				errors.append("letter %s has an unknown good %s" % [l.id, good])
	privileges.clear()
	for def: Resource in load_dir(PRIVILEGES_DIR):
		var p := def as PrivilegeDef
		if p == null or p.id == &"" or privileges.has(p.id) or p.planned != p.cost.is_empty():
			errors.append("bad or duplicate privilege in %s" % PRIVILEGES_DIR)
			continue
		privileges[p.id] = p
		for good: StringName in p.cost:
			if not goods.has(good):
				errors.append("privilege %s costs an unknown good %s" % [p.id, good])
	for id: StringName in privileges:
		for other: StringName in privileges[id].needs:
			if not privileges.has(other):
				errors.append("privilege %s needs an unknown one %s" % [id, other])
	ships.clear()
	for def: Resource in load_dir(SHIPS_DIR):
		var s := def as ShipDef
		if s == null or s.id == &"" or ships.has(s.id) or s.stage_cost.is_empty() != (s.foreign or s.prize) or s.names.is_empty():
			errors.append("bad or duplicate ship in %s" % SHIPS_DIR)
			continue
		ships[s.id] = s
		for good: StringName in s.stage_cost:
			if not goods.has(good):
				errors.append("ship %s is built from an unknown good %s" % [s.id, good])
	merchants.clear()
	for def: Resource in load_dir(MERCHANTS_DIR):
		var m := def as MerchantDef
		if m == null or m.id == &"" or merchants.has(m.id) or m.wants.is_empty() or not ships.has(m.ship) or not ships[m.ship].foreign:
			errors.append("bad or duplicate merchant in %s" % MERCHANTS_DIR)
			continue
		merchants[m.id] = m
		for good: StringName in m.wants + ([m.gives] as Array[StringName]):
			if not goods.has(good):
				errors.append("merchant %s trades in an unknown good %s" % [m.id, good])
	commissions.clear()
	for def: Resource in load_dir(COMMISSIONS_DIR):
		var c := def as CommissionDef
		if c == null or c.id == &"" or commissions.has(c.id) or c.level < 1 or c.level > 3 or c.ships.is_empty() or c.gold < 1:
			errors.append("bad or duplicate commission in %s" % COMMISSIONS_DIR)
			continue
		commissions[c.id] = c
	names = load(NAMES_PATH) as NameList
	if names == null or names.female.is_empty() or names.male.is_empty() or names.family.is_empty():
		errors.append("no names in %s" % NAMES_PATH)
	setups.clear()
	for path: String in _names(SETUP_DIR):
		var s := load(SETUP_DIR.path_join(path)) as GameSetup
		if s == null:
			errors.append("bad game setup %s" % path)
			continue
		setups[StringName(path.get_basename().get_basename())] = s
		for good: StringName in s.starting_goods:
			if not goods.has(good):
				errors.append("setup %s starts with an unknown good %s" % [path, good])
	if not setups.has(&"normal"):
		errors.append("no normal game setup in %s" % SETUP_DIR)
	for def: Resource in load_dir(TERRAIN_DIR):
		var t := def as TerrainDef
		if t == null or t.id == &"" or terrains.has(t.id):
			errors.append("bad or duplicate terrain in %s" % TERRAIN_DIR)
		else:
			terrains[t.id] = t


func add_good(def: GoodDef) -> void:
	if def == null:
		errors.append("a file in %s is not a GoodDef" % GOODS_DIR)
	elif def.id == &"":
		errors.append("good without an id: %s" % def.resource_path)
	elif goods.has(def.id):
		errors.append("duplicate good id: %s" % def.id)
	else:
		goods[def.id] = def


func good(id: StringName) -> GoodDef:
	return goods.get(id) as GoodDef


func terrain(id: StringName) -> TerrainDef:
	return terrains.get(id) as TerrainDef


func has_good(id: StringName) -> bool:
	return goods.has(id)


func building(id: StringName) -> BuildingDef:
	return buildings.get(id) as BuildingDef


## A copy of a ready-made setup (the copy can be tailored without changing the original).
func setup(id: StringName = &"normal") -> GameSetup:
	var s: GameSetup = setups.get(id, setups.get(&"normal"))
	return s.duplicate(true) as GameSetup if s else GameSetup.new()


static func _names(dir: String) -> Array[String]:
	var out: Array[String] = []
	if DirAccess.dir_exists_absolute(dir):
		for file_name: String in ResourceLoader.list_directory(dir):
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				out.append(file_name)
	out.sort()
	return out


## Every resource in a folder, sorted by file name. ResourceLoader.list_directory also sees the
## remapped (binary) files of an exported game and of an update pack.
static func load_dir(dir: String) -> Array[Resource]:
	var out: Array[Resource] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var names := Array(ResourceLoader.list_directory(dir))
	names.sort()
	for file_name: String in names:
		if file_name.ends_with(".tres") or file_name.ends_with(".res"):
			out.append(load(dir.path_join(file_name)))
	return out
