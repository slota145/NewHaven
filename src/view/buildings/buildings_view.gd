class_name BuildingsView
extends Node3D
## Draws the buildings and construction sites of the simulation. Listens to its events; construction sites
## are rebuilt as their progress grows (in 10 % steps, so only a few meshes change per second).
## A "!" floats above a building whose production is stuck (no input, no trees, ...).

## Stages of a growing crop, each its own mesh.
const CROP_STEPS := 20
## Game minutes a building must stand before it is marked with "!".
const MARK_AFTER := 90

var material: Material
var _sim: Simulation
var _nodes: Dictionary[int, MeshInstance3D] = {}
var _shown_step: Dictionary[int, int] = {}
var _marks: Dictionary[int, Label3D] = {}
var _mark_timer := 0.0
var _stuck_since: Dictionary[int, int] = {}
## Turning sails of the windmills.
var _sails: Dictionary[int, MeshInstance3D] = {}
## The camera (to know which walls are in the way).
var rig: CameraRig
## Optional: nothing turns while the game is paused.
var clock: SimClock
## Buildings one can look into now: the chosen one and those just closing.
var _opened: Dictionary[int, OpenedBuilding] = {}


func setup(sim: Simulation, p_material: Material) -> void:
	_sim = sim
	material = p_material
	sim.events.building_placed.connect(_refresh)
	sim.events.building_completed.connect(_refresh)
	sim.events.building_removed.connect(_remove)
	for id: int in sim.buildings.buildings:
		_refresh(id)


func _process(delta: float) -> void:
	if _sim == null:
		return
	_mark_timer -= delta
	if _mark_timer <= 0.0:
		_mark_timer = 0.25
		_update_marks()
	for id: int in _sails:
		var mill: Building = _sim.buildings.buildings.get(id)
		_sails[id].visible = not _opened.has(id)
		if mill and mill.status == ProductionSystem.Status.WORKING and _clock_runs():
			_sails[id].rotate_object_local(Vector3.BACK, delta * 1.1)
	for id: int in _opened:
		if _opened[id].light:
			var hours := _sim.calendar.minute_of_day(_sim.tick) / 60.0
			var dark := maxf(1.0 - smoothstep(5.5, 8.0, hours), smoothstep(16.5, 19.0, hours))
			_opened[id].light.light_energy = (0.3 + 1.7 * dark) * _opened[id].amount
	for id: int in _nodes:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null:
			continue
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if b.done and def.field and _crop_step(b, def) != _shown_step.get(id, -1):
			_refresh(id)
		elif not b.done and floori(b.progress(_sim.tick) * 10.0) != _shown_step.get(id, -1):
			_refresh(id)


## Opens the building to look inside and shuts the one open before (0 = only shut).
func open(id: int) -> void:
	for other: int in _opened:
		_opened[other].closing = other != id
	var b: Building = _sim.buildings.buildings.get(id)
	var def: BuildingDef = _sim.building_defs.get(b.def_id) if b else null
	if def == null or not b.done or def.field or def.pit or _opened.has(id):
		return
	var o := OpenedBuilding.new()
	add_child(o)
	o.setup(def, b, material, rig)
	o.transform = _nodes[id].transform
	o.closed.connect(_shut.bind(id))
	_opened[id] = o
	_nodes[id].visible = false


func is_open(id: int) -> bool:
	return _opened.has(id)


func _shut(id: int) -> void:
	if _opened.has(id):
		_opened[id].queue_free()
		_opened.erase(id)
	if _nodes.has(id):
		_nodes[id].visible = true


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
	if def.field and b.done:
		_shown_step[id] = _crop_step(b, def)
		node.mesh = BuildingModels.build(def, b, 1.0, -1.0, float(_shown_step[id]) / CROP_STEPS)
	else:
		node.mesh = BuildingModels.build(def, b, floorf(progress * 10.0) / 10.0)
	var centre := Vector2(b.origin) + Vector2(b.size) * 0.5
	node.transform = Transform3D(Basis(Vector3.UP, b.rotation * PI * 0.5),
		Vector3(centre.x, b.base_height * RegionMap.HEIGHT_STEP, centre.y))
	if def.sails and b.done and not _sails.has(id):
		_add_sails(id, def)


func _crop_step(b: Building, def: BuildingDef) -> int:
	return floori(ProductionSystem.progress(b, def) * CROP_STEPS)


func _add_sails(id: int, def: BuildingDef) -> void:
	var pivot := MeshInstance3D.new()
	pivot.mesh = BuildingModels.sails()
	pivot.material_override = material
	add_child(pivot)
	pivot.transform = _nodes[id].transform * Transform3D(Basis.IDENTITY, BuildingModels.sails_place(def))
	_sails[id] = pivot


func _update_marks() -> void:
	for id: int in _nodes:
		var b: Building = _sim.buildings.buildings.get(id)
		var stuck := b != null and b.done and (b.status as ProductionSystem.Status) in ProductionSystem.PROBLEMS
		# standing for a moment is normal while somebody is on the way with goods
		if not stuck:
			_stuck_since.erase(id)
		elif not _stuck_since.has(id):
			_stuck_since[id] = _sim.tick
		stuck = stuck and _sim.tick - _stuck_since[id] >= MARK_AFTER
		var mark: Label3D = _marks.get(id)
		if stuck and mark == null:
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			mark = Label3D.new()
			mark.text = "!"
			mark.font_size = 160
			mark.outline_size = 36
			mark.modulate = Color("#ffcf4a")
			mark.outline_modulate = Color("#3b2415")
			mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			mark.no_depth_test = true
			mark.fixed_size = false
			mark.pixel_size = 0.01
			var centre := Vector2(b.origin) + Vector2(b.size) * 0.5
			var top := b.base_height * RegionMap.HEIGHT_STEP + (def.wall_height if def else 3.0) + 4.5
			mark.position = Vector3(centre.x, top, centre.y)
			add_child(mark)
			_marks[id] = mark
		elif not stuck and mark != null:
			mark.queue_free()
			_marks.erase(id)


func _clock_runs() -> bool:
	return clock == null or not clock.paused


func _remove(id: int) -> void:
	_shut(id)
	if _sails.has(id):
		_sails[id].queue_free()
		_sails.erase(id)
	var mark: Label3D = _marks.get(id)
	if mark:
		mark.queue_free()
		_marks.erase(id)
	var node: MeshInstance3D = _nodes.get(id)
	if node:
		node.queue_free()
	_nodes.erase(id)
	_shown_step.erase(id)
