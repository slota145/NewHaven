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
