class_name GameLaunch
extends RefCounted
## Hands the chosen setup from the "New game" screen (or a tool) over to the game scene.

const GAME_SCENE := "res://scenes/game.tscn"

## Setup of the next game; null = the normal one.
static var setup: GameSetup


## The setup to start with, always with a seed. Used once: the next game needs its own.
static func take() -> GameSetup:
	var s := setup if setup != null else DefDatabase.setup(&"normal")
	setup = null
	if s.world_seed <= 0:
		s.world_seed = randi_range(1, GameSetup.MAX_SEED)
	return s
