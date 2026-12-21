class_name GameSetup
extends Resource
## How a new game starts (decision D18): the player tailors these on the "New game" screen (from M5b),
## or picks a ready set from res://data/setup/. Every starting value lives here, never hard-coded.
## More options join as their systems arrive (settlers in M5, growth speed, ...).

@export var display_name: String
@export_multiline var description: String
## 0 = a random seed when the game starts.
@export var world_seed: int = 0
## Side of the region in metres.
@export var region_size: int = 128
## Goods in the settlement's stock at the start.
@export var starting_goods: Dictionary[StringName, int] = {}
## Construction time multiplier (0.5 = twice as fast).
@export var build_time_multiplier: float = 1.0
## Free mode: buildings cost nothing.
@export var free_building := false
