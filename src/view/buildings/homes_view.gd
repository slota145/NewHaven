class_name HomesView
extends Node3D
## Draws what families have by their houses (HomeYard): pots, benches, toys and the washing. One MultiMesh for every kind
## of thing; only near the camera. Knows where each washing line is, for the one who hangs things up (CitizensView).

const FAR := 80.0
const SHADER := preload("res://assets/shaders/laundry.gdshader")

var rig: CameraRig
var lines: Dictionary[int, HomeYard.Line] = {}
var _sim: Simulation
var _material: Material
var _cloth := ShaderMaterial.new()
var _kinds: Dictionary[StringName, MultiMesh] = {}
var _counts: Dictionary[StringName, int] = {}
var _timer := 0.0
var _search := 0


func setup(sim: Simulation, material: Material) -> void:
	_sim = sim
	_material = material
	_cloth.shader = SHADER


func _process(delta: float) -> void:
	_timer -= delta
	if _sim and _timer <= 0.0:
		_timer = 0.4
		update()


func update() -> void:
	_counts.clear()
	_look_for_lines()
	var eye := rig.camera.global_position if rig else Vector3.ZERO
	var day := _sim.calendar.day(_sim.tick)
	var winter := _sim.calendar.season(_sim.tick) == 3
	var gardens: Dictionary[int, bool] = {}  # once for a house of two families
	for w: Dwelling in _sim.population.dwellings.values():
		var h: Household = _sim.population.households.get(w.household_id)
		var b: Building = _sim.buildings.buildings.get(w.building_id)
		if h == null or b == null or not b.done:
			continue
		if rig and eye.distance_to(BuildingModels.place(b).origin) > FAR:
			continue
		if _sim.gardens.plots.has(b.id) and not gardens.has(b.id):
			gardens[b.id] = true
			_put(GardenPlot.kind(b.id, _sim.calendar, _sim.tick), GardenPlot.place(_sim.gardens, _sim.gardens.plots[b.id]))
			if _sim.comforts.trees.has(b.id):
				_put(GardenPlot.tree_kind(_sim, b.id), GardenPlot.place(_sim.gardens, _sim.gardens.plots[b.id]))
		var def: BuildingDef = _sim.building_defs[b.def_id]
		if HomeLife.family(_sim, b) != h:
			continue
		for thing: Array in HomeYard.things(_sim, b, def, h):
			_put(thing[0], BuildingModels.within(b, thing[1] as Transform3D))
		if lines.has(b.id):
			_string(b, h, lines[b.id], day, winter)
	for kind: StringName in _kinds:
		_kinds[kind].visible_instance_count = _counts.get(kind, 0)


func _string(b: Building, h: Household, l: HomeYard.Line, day: int, winter: bool) -> void:
	_put(&"pole", Transform3D(Basis.IDENTITY, l.from))
	_put(&"pole", Transform3D(Basis.IDENTITY, l.to))
	var along := l.to - l.from
	var right := along.normalized()
	var basis := Basis(right, Vector3.UP, right.cross(Vector3.UP))
	_put(&"rope", Transform3D(basis * Basis.from_scale(Vector3(along.length(), 1, 1)), l.from))
	if not HomeYard.wash_day(b.id, day, winter):
		return
	var all := HomeYard.clothes(_sim, h)
	var hung := HomeYard.washing(b.id, _sim.calendar.minute_of_day(_sim.tick), all.size(), l.length, _sim.weather.starts_today()).hung
	var wide := 0.0
	for piece: Array in all:
		wide += piece[3] as float
	var gap := (along.length() - 0.3 - wide) / all.size()
	var x := 0.15
	for i: int in all.size():
		var piece := all[i]
		x += gap * 0.5 + (piece[3] as float) * 0.5
		if i < hung:
			var c: Color = piece[1]
			_put(piece[0], Transform3D(basis * Basis.from_scale(Vector3.ONE * (piece[2] as float)), l.from + right * x), Color(c.r, c.g, c.b, 1.0 if winter else 0.0))
		x += gap * 0.5 + (piece[3] as float) * 0.5


## Keeps the lines that still have room, and looks for new places, a few houses at a time.
func _look_for_lines() -> void:
	var taken: Dictionary[int, bool] = {}
	for b: Building in _sim.buildings.buildings.values():
		var d := b.door()
		if _sim.region.in_bounds(d.x, d.y):
			taken[_sim.region.index(d.x, d.y)] = true
	var homes: Dictionary[int, bool] = {}
	for w: Dwelling in _sim.population.dwellings.values():
		if w.household_id:
			homes[w.building_id] = true
	for id: int in lines.keys():
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not homes.has(id) or not HomeYard.still_free(_sim, b, lines[id], taken):
			lines.erase(id)
			continue
		for cell: int in lines[id].cells:
			taken[cell] = true
	_search += 1
	for id: int in homes:
		var b: Building = _sim.buildings.buildings.get(id)
		if lines.has(id) or b == null or not b.done or _search > 1 and (id + _search) % 6:
			continue
		var l := HomeYard.find_line(_sim, b, _sim.building_defs[b.def_id], taken)
		if l:
			lines[id] = l
			for cell: int in l.cells:
				taken[cell] = true


func _put(kind: StringName, at: Transform3D, data := Color()) -> void:
	var cloth := kind in HomeYard.GARMENTS
	if not _kinds.has(kind):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = cloth
		mm.mesh = HomeYard.garment(kind) if cloth else GardenPlot.model(kind) if kind.begins_with("plot_") else HomeYard.model(kind)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = _cloth if cloth else _material
		node.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(_sim.region.size + 4, 70, _sim.region.size + 4))
		add_child(node)
		_kinds[kind] = mm
	var list := _kinds[kind]
	var n: int = _counts.get(kind, 0)
	if n >= list.instance_count:
		var old := list.buffer
		list.instance_count = maxi(16, list.instance_count * 2)
		if not old.is_empty():
			var buffer := list.buffer
			for i: int in old.size():
				buffer[i] = old[i]
			list.buffer = buffer
	list.set_instance_transform(n, at)
	if cloth:
		list.set_instance_custom_data(n, data)
	_counts[kind] = n + 1
