class_name BuildingDef
extends Resource
## A kind of building: size on the 1 m grid, cost, build time and (for now) the look of its placeholder model.
## Instances in res://data/buildings/*.tres; the simulation refers to them by id.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Group in the build menu: housing, production, storage, ...
@export var category: StringName
## Size in metres (cells) before rotation: x = width, y = depth.
@export var footprint := Vector2i(4, 4)
## Goods taken from the settlement stock when the building is placed.
@export var build_cost: Dictionary[StringName, int] = {}
## Game minutes (ticks) the construction takes.
@export var build_time: int = 240
## Ground it may stand on (TerrainDef ids); empty = any buildable ground.
@export var allowed_terrain: Array[StringName] = []
## Levelling a slope (in 0.25 m steps): the building may dig into the ground by up to max_cut (the ground
## under it is lowered) and stand on a stone foundation up to max_fill high on the lower side.
## Together they are the largest height difference inside the footprint.
@export var max_cut: int = 2
@export var max_fill: int = 6

## Dwellings (flats) in the building and how many people each holds (decision D6), e.g. [4] for a small house,
## [6, 6] for a town house with two flats. Empty = nobody lives there.
@export var dwellings: PackedInt32Array = []

@export_group("Production")
## Work places (0 = the building does not produce).
@export var workers: int = 0
## What its workers are called.
@export var job_male: String = "robotnik"
@export var job_female: String = "robotnica"
## One production cycle: takes recipe_inputs from the building's input buffer, works recipe_time minutes
## at full staff (fewer workers = slower; only in working hours) and puts recipe_outputs to its output buffer.
@export var recipe_inputs: Dictionary[StringName, int] = {}
@export var recipe_outputs: Dictionary[StringName, int] = {}
@export var recipe_time: int = 0
## What each cycle takes from the land: &"tree" = cuts the nearest tree within work_radius.
@export var harvest: StringName = &""
## Metres from the building's centre.
@export var work_radius: int = 0
## How many cycles of goods the input and output buffers hold.
@export var buffer_cycles: int = 2


func produces() -> bool:
	return workers > 0 and recipe_time > 0 and not recipe_outputs.is_empty()


@export_group("Placeholder look")
@export var wall_color := Color(0.94, 0.89, 0.78)
@export var roof_color := Color(0.71, 0.26, 0.18)
@export var wall_height: float = 3.0
@export var chimney := false
