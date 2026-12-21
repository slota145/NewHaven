class_name TerrainDef
extends Resource
## A kind of ground in a region (meadow, forest floor, sand, rock, marsh, water).
## Instances in res://data/terrain/*.tres; the region map refers to them by id.

@export var id: StringName
@export var display_name: String
## Colour of the ground top (from the palette, docs/STYLE_GUIDE.md).
@export var color: Color = Color.WHITE
## How the season shader treats it: 0 = not alive (sand, rock), 0.5 = evergreen (only snow),
## 0.75 = grass (mild seasonal colours), 1 = deciduous leaves (strong autumn colours).
@export_range(0.0, 1.0) var vegetation: float = 0.0
@export var buildable := true
## Walking cost multiplier (1 = normal ground; roads will be cheaper).
@export var move_cost: float = 1.0
