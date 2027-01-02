class_name WaresShow
extends Node3D
## The best pieces the governor made, shown at every workshop where such things are made (GovernorWares.looks): PotBench, LoafStall.

const EVERY := 0.7
const SEEN := 70.0

var _sim: Simulation
var _wood: Material
var _wait := 0.0
var _key := ""


func setup(sim: Simulation, wood: Material) -> void:
	_sim = sim
	_wood = wood


func wares() -> GovernorWares:
	return null


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY
	refresh()


func refresh() -> void:
	var has := wares()
	var all: Array[Building] = []
	var key := str(has.version)
	if not has.looks.is_empty():
		for b: Building in _sim.buildings.buildings.values():
			if b.def_id == has.works and b.done:
				all.append(b)
				key += "/%d %s %d %s" % [b.id, b.origin, b.rotation, b.flip]
	if key == _key:
		return
	_key = key
	for c: Node in get_children():
		c.queue_free()
	for b: Building in all:
		_fill(b, has.looks)


func _stand(b: Building, m: MeshBuilder) -> void:
	var node := MeshInstance3D.new()
	node.mesh = BuildingModels.mirrored(m.build(), false) if b.flip else m.build()
	node.material_override = _wood
	node.transform = BuildingModels.place(b)
	node.visibility_range_end = SEEN
	add_child(node)


func _fill(_b: Building, _looks: Dictionary[int, Dictionary]) -> void:
	pass
