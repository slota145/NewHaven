class_name GoodDef
extends Resource
## A good: something produced, stored, carried and traded (wood, planks, bread...).
## Named "Good" and not "Resource", because Resource is Godot's own class.
## Instances live in res://data/goods/*.tres; other definitions refer to them by id.

@export var id: StringName
@export var display_name: String
## Group in the UI and in storage rules: raw, material, food, ...
@export var category: StringName
## Placeholder colour until goods have icons.
@export var color: Color = Color.WHITE
