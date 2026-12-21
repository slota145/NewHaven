extends Node
## All game definitions (autoload "DefDatabase"), loaded once at start from res://data/.
## Read-only during the game. The simulation looks definitions up by id (StringName), never by file path.
## validate() lists every problem at start, so a broken reference shows up at once, not hours into a game.

const GOODS_DIR := "res://data/goods"
const TERRAIN_DIR := "res://data/terrain"
const BALANCE_PATH := "res://data/balance/balance_default.tres"

var goods: Dictionary[StringName, GoodDef] = {}
var balance: BalanceConfig
var terrains: Dictionary[StringName, TerrainDef] = {}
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
