class_name PrivilegeDef
extends Resource
## A page of the royal book (docs/VISION.md, section 9): what the king grants and what has to be sent for it.
## Instances live in res://data/privileges/*.tres (made by tools/make_data.gd).

@export var id: StringName
## port, fields, crafts, town or beauty.
@export var tab: StringName
## Column and row of its medallion on the page (3 x 3).
@export var place: Vector2i
@export var title: String
@export_multiline var text: String
## Picture on the medallion (path in assets/ui without .png), and the one on the right page (in assets/ui/book).
@export var icon: String
@export var picture: String
## Ids of the pages that must be granted first.
@export var needs: Array[StringName] = []
@export var cost: Dictionary[StringName, int] = {}
## New limits: field_cells, harbour_depth, crane_loads (read by the simulation).
@export var effects: Dictionary[StringName, float] = {}
## Only a promise so far: drawn in pale ink, cannot be paid for yet.
@export var planned: bool = false
