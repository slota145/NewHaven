class_name BuildingsView
extends Node3D
## Draws the buildings and construction sites of the simulation. Listens to its events; construction sites
## are rebuilt as their progress grows (in 10 % steps, so only a few meshes change per second).

var material: Material
var _sim: Simulation
var _nodes: Dictionary[int, MeshInstance3D] = {}
var _shown_step: Dictionary[int, int] = {}


func setup(sim: Simulation, p_material: Material) -> void:
	_sim = sim
	material = p_material
	sim.events.building_placed.connect(_refresh)
	sim.events.building_completed.connect(_refresh)
	sim.events.building_removed.connect(_remove)
	for id: int in sim.buildings.buildings:
		_refresh(id)


func _process(_delta: float) -> void:
	if _sim == null:
		return
	for id: int in _nodes:
		var b: Building = _sim.buildings.buildings.get(id)
		if b and not b.done and floori(b.progress(_sim.tick) * 10.0) != _shown_step.get(id, -1):
			_refresh(id)


func _refresh(id: int) -> void:
	var b: Building = _sim.buildings.buildings.get(id)
	if b == null:
		return
	var def: BuildingDef = _sim.building_defs.get(b.def_id)
	var node: MeshInstance3D = _nodes.get(id)
	if node == null:
		node = MeshInstance3D.new()
		node.material_override = material
		add_child(node)
		_nodes[id] = node
	var progress := b.progress(_sim.tick)
	_shown_step[id] = floori(progress * 10.0)
	node.mesh = BuildingModels.build(def, b, floorf(progress * 10.0) / 10.0)
	var centre := Vector2(b.origin) + Vector2(b.size) * 0.5
	node.transform = Transform3D(Basis(Vector3.UP, b.rotation * PI * 0.5),
		Vector3(centre.x, b.base_height * RegionMap.HEIGHT_STEP, centre.y))


func _remove(id: int) -> void:
	var node: MeshInstance3D = _nodes.get(id)
	if node:
		node.queue_free()
	_nodes.erase(id)
	_shown_step.erase(id)
