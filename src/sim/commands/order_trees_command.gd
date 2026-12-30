class_name OrderTreesCommand
extends SimCommand
## The player marks trees to be felled or places for new ones; the same again calls it off (Forestry).

var kind: Forestry.Kind
var cells: PackedInt32Array
var sort: Forestry.Sort
## A single place was pointed at.
var one: bool


func _init(p_kind: Forestry.Kind, p_cells: PackedInt32Array, p_sort := Forestry.Sort.MIXED, p_one := false) -> void:
	kind = p_kind
	cells = p_cells
	sort = p_sort
	one = p_one


func apply(sim: Simulation) -> void:
	sim.forestry.order(kind, cells, sort, one)
