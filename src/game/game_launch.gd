class_name GameLaunch
extends RefCounted
## Hands the chosen setup from the "New game" screen (or a tool), or a saved game, over to the game scene.

const GAME_SCENE := "res://scenes/game.tscn"

## Setup of the next game; null = the normal one.
static var setup: GameSetup
## A saved game to go on with (SaveFiles.read), or empty for a new game.
static var saved: Dictionary = {}
## The next game scene is the performance test; and its report, for the menu to show.
static var benchmark := false
static var benchmark_report := ""
## The game scene is ready in its first frame, without a loading screen (tests, pictures).
static var at_once := DisplayServer.get_name() == "headless"


## The setup to start with, always with a seed. Used once: the next game needs its own.
static func take() -> GameSetup:
	var s := setup if setup != null else DefDatabase.setup(&"normal")
	setup = null
	if s.world_seed <= 0:
		s.world_seed = randi_range(1, GameSetup.MAX_SEED)
	return s


## The saved game to load, once.
static func take_saved() -> Dictionary:
	var s := saved
	saved = {}
	return s


## Reads a save for the next game scene; false when it cannot be read.
static func open_save(path: String) -> bool:
	var data := SaveFiles.read(path)
	if not data.get("sim") is Dictionary:
		return false
	saved = data
	return true


## Goes to the game scene. The loading screen comes at once: just opening the scene takes a moment.
static func enter(tree: SceneTree) -> void:
	if not at_once:
		LoadProgress.stage(0.0, 0.0)
		tree.current_scene.add_child(LoadingScreen.new(heading(saved)))
		await tree.process_frame
		await tree.process_frame
	tree.change_scene_to_file.call_deferred(GAME_SCENE)


static func heading(save: Dictionary) -> String:
	if benchmark or save.is_empty():
		return "Płyniemy ku nowym ziemiom"
	var state: Dictionary = save["sim"]
	var with: Dictionary = state.get("setup", {})
	return "Wracamy do osady %s" % with.get("name", "")


## A new game with everything the game's data holds, or the saved one. May run beside the main thread.
static func make(setup: GameSetup, saved: Dictionary = {}) -> Simulation:
	var sim := Simulation.new(DefDatabase.balance, setup, DefDatabase.buildings, DefDatabase.terrains,
		DefDatabase.names, DefDatabase.letters, DefDatabase.privileges, DefDatabase.ships, DefDatabase.merchants)
	if not saved.is_empty():
		sim.from_dict(saved)
	return sim
