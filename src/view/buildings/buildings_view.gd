class_name BuildingsView
extends Node3D
## Draws the buildings and construction sites of the simulation. Listens to its events; construction sites
## are rebuilt as their progress grows (in 10 % steps, so only a few meshes change per second).
## A "!" floats above a building whose production is stuck (no input, no trees, ...).

## Game minutes a building must stand before it is marked with "!".
const MARK_AFTER := 90

## Beyond this distance buildings are drawn in their simple form (m).
const FAR := 75.0
const PUFFS := 8
const SMOKE_SHADER := preload("res://assets/shaders/smoke.gdshader")

var material: Material
## The same with shining windows (null: windows stay dark).
var lit_material: Material
var _smoke := MultiMesh.new()
var _smoke_material := ShaderMaterial.new()
var _smoking: Array[int] = []
var _life_timer := 0.0
## Buildings in their simple form, shown from far away.
var _far: Dictionary[int, MeshInstance3D] = {}
var _sim: Simulation
var _nodes: Dictionary[int, MeshInstance3D] = {}
var _shown_step: Dictionary[int, int] = {}
## What is being added to older buildings.
var _annexes: Dictionary[int, MeshInstance3D] = {}
var _marks: Dictionary[int, Label3D] = {}
## Whether houses look as in winter, and those that do not yet look as they should.
var _winter := false
var _old_look: Array[int] = []
var _glazed: Dictionary[int, bool] = {}
var _tiled: Dictionary[int, int] = {}
var _painted: Dictionary[int, bool] = {}
var _mark_timer := 0.0
var _stuck_since: Dictionary[int, int] = {}
## Turning sails of the windmills.
var _sails: Dictionary[int, MeshInstance3D] = {}
## Moving cranes of the quarries.
## Benches, pots and washing by the houses.
var homes := HomesView.new()
var _cranes: Dictionary[int, QuarryCrane] = {}
## Ships growing on the slipways.
var _stocks: Dictionary[int, ShipOnStocks] = {}
## Cranes on the quays.
var _lift_time := 0.0
var _lifts: Dictionary[int, HarbourCraneView] = {}
## The camera (to know which walls are in the way).
var rig: CameraRig
## Optional: nothing turns while the game is paused.
var clock: SimClock
## Buildings one can look into now: the chosen one and those just closing.
var _opened: Dictionary[int, OpenedBuilding] = {}
## Town houses that bow down (0..1), so that one can look into their neighbour.
var _bowed: Dictionary[int, float] = {}


func setup(sim: Simulation, p_material: Material) -> void:
	_sim = sim
	material = p_material
	_add_smoke()
	homes.setup(sim, material)
	add_child(homes)
	_winter = sim.calendar.season(sim.tick) == 3
	HouseModels.winter = _winter
	HouseModels.glazed = sim.comforts.glazed
	HouseModels.tiled = sim.comforts.roofs
	HouseModels.painted = sim.comforts.painted
	sim.events.building_placed.connect(_refresh)
	sim.events.building_completed.connect(_refresh)
	sim.events.building_changed.connect(_on_changed)
	sim.events.building_removed.connect(_remove)
	for id: int in sim.buildings.buildings:
		_refresh(id)


func _process(delta: float) -> void:
	homes.rig = rig
	if _sim == null:
		return
	_follow_season()
	_mark_timer -= delta
	if _mark_timer <= 0.0:
		_mark_timer = 0.25
		_update_marks()
	_life_timer -= delta
	if _life_timer <= 0.0:
		_life_timer = 0.5
		_update_life()
	for id: int in _sails:
		var mill: Building = _sim.buildings.buildings.get(id)
		_sails[id].visible = not _opened.has(id)
		if mill and mill.status == ProductionSystem.Status.WORKING and _clock_runs():
			_sails[id].rotate_object_local(Vector3.BACK, delta * 1.1)
	for id: int in _cranes:
		if rig == null or rig.camera.global_position.distance_to(_cranes[id].global_position) < FAR + 10.0:
			_cranes[id].advance(delta)
	var now := _sim.tick + (clock.alpha() if clock else 0.0)
	for id: int in _lifts:
		_lifts[id].advance(clampf(now - _lift_time, 0.0, 6.0))
	_lift_time = now
	for id: int in _stocks:
		if rig == null or rig.camera.global_position.distance_to(_stocks[id].global_position) < ShipOnStocks.FAR + 10.0:
			_stocks[id].advance(clock.alpha() if clock else 0.0)
	for id: int in _opened:
		if _opened[id].light:
			var hours := _sim.calendar.minute_of_day(_sim.tick) / 60.0
			var dark := maxf(1.0 - smoothstep(5.5, 8.0, hours), smoothstep(16.5, 19.0, hours))
			_opened[id].light.light_energy = (0.3 + 1.7 * dark) * _opened[id].amount * _opened[id].dim
	_bow(delta)
	for id: int in _nodes:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null:
			continue
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		if b.done and def.sown():
			var field := _nodes[id] as FieldNode
			field.share_out(b.workers)
			field.grow(ProductionSystem.smooth_progress(b, def, clock.alpha() if clock else 0.0), _waiting(b, def))
		elif not b.done and floori(b.progress(_sim.tick) * 10.0) != _shown_step.get(id, -1):
			_refresh(id)
		elif b.adding and floori(b.elapsed(_sim.tick) * 10.0) != _shown_step.get(id, -1):
			_show_annex(b, def)


## Flowers at the windows come and go with the winter: a few houses at a time.
func _follow_season() -> void:
	var winter := _sim.calendar.season(_sim.tick) == 3
	if winter != HouseModels.winter:
		HouseModels.winter = winter
	if winter != _winter:
		_winter = winter
		_old_look.clear()
		for id: int in _nodes:
			var b: Building = _sim.buildings.buildings.get(id)
			if b and b.done and HouseModels.is_house(_sim.building_defs[b.def_id]):
				_old_look.append(id)
	for id: int in _sim.comforts.glazed:
		if not _glazed.has(id):
			_glazed[id] = true
			_old_look.append(id)
	for id: int in _sim.comforts.painted:
		if not _painted.has(id):
			_painted[id] = true
			_old_look.append(id)
	for id: int in _sim.comforts.roofs:
		if _tiled.get(id, -1) != _sim.comforts.roofs[id]:
			_tiled[id] = _sim.comforts.roofs[id]
			_old_look.append(id)
	for i: int in mini(2, _old_look.size()):
		var id: int = _old_look.pop_back()
		if _sim.buildings.buildings.has(id) and not _opened.has(id):
			_on_changed(id)


## Something is being added to a building, or was: it may be its mirror image now.
func _on_changed(id: int) -> void:
	var b: Building = _sim.buildings.buildings[id]
	var was_open := is_open(id) and not _opened[id].closing
	_shut(id)
	if _far.has(id):
		_far[id].queue_free()
		_far.erase(id)
	if _annexes.has(id) and not b.adding:
		_annexes[id].queue_free()
		_annexes.erase(id)
	_refresh(id)
	_smoking.clear()
	_life_timer = 0.0
	if was_open:
		open(id)


func _show_annex(b: Building, def: BuildingDef) -> void:
	if not _annexes.has(b.id):
		_annexes[b.id] = MeshInstance3D.new()
		_annexes[b.id].material_override = material
		add_child(_annexes[b.id])
	_shown_step[b.id] = floori(b.elapsed(_sim.tick) * 10.0)
	_annexes[b.id].mesh = BuildingModels.annex(def, b, minf(_shown_step[b.id] / 10.0, 0.95))
	_annexes[b.id].transform = BuildingModels.place(b)


## Sheaves or crates at the gate of a field.
static func _waiting(b: Building, def: BuildingDef) -> int:
	var n := 0
	for good: StringName in b.output:
		n += b.output[good]
	return ceili(float(n) / Farming.load_size(def))


## Opens the building to look inside and shuts the one open before (0 = only shut).
func open(id: int) -> void:
	for other: int in _opened:
		_opened[other].closing = other != id
	var b: Building = _sim.buildings.buildings.get(id)
	var def: BuildingDef = _sim.building_defs.get(b.def_id) if b else null
	if def == null or not b.done or def.field or def.pit or def.slip or _opened.has(id):
		return
	var o := OpenedBuilding.new()
	add_child(o)
	o.setup(def, b, material, rig)
	o.transform = _nodes[id].transform
	o.closed.connect(_shut.bind(id))
	_opened[id] = o
	_nodes[id].visible = false


## In a street wall to wall the houses between the camera and the opened one sink like its own walls.
func _bow(delta: float) -> void:
	var goal: Dictionary[int, bool] = {}
	for id: int in _opened:
		var b: Building = _sim.buildings.buildings.get(id)
		if b and not _opened[id].closing and TownModels.has(_sim.building_defs[b.def_id]):
			for side: int in 2:
				if _opened[id].hidden_walls()[side]:
					for next: int in town_neighbours(b, side):
						goal[next] = true
	for id: int in goal:
		if not _bowed.has(id):
			_bowed[id] = 0.0
	for id: int in _bowed.keys():
		if not _nodes.has(id) or not _sim.buildings.buildings.has(id):
			_bowed.erase(id)
			continue
		_bowed[id] = move_toward(_bowed[id], 1.0 if goal.has(id) else 0.0, delta / OpenedBuilding.SECONDS)
		var high := 1.0 - 0.95 * smoothstep(0.0, 1.0, _bowed[id])
		_nodes[id].transform.basis = BuildingModels.place(_sim.buildings.buildings[id]).basis * Basis.from_scale(Vector3(1.0, high, 1.0))
		if _bowed[id] <= 0.0:
			_bowed.erase(id)


## The next two town houses built wall to wall with this one (side: 0 = +x of the model, 1 = -x).
func town_neighbours(b: Building, side: int) -> Array[int]:
	var out: Array[int] = []
	var step := BuildingModels.place(b).basis * Vector3(1.0 if side == 0 else -1.0, 0.0, 0.0) * TownModels.RECT.size.x
	for i: int in [1, 2]:
		var x := floori(b.middle().x + step.x * i)
		var z := floori(b.middle().y + step.z * i)
		var other: Building = _sim.buildings.buildings.get(_sim.buildings.occupancy[_sim.region.index(x, z)]) if _sim.region.in_bounds(x, z) else null
		if other == null or not other.done or not TownModels.has(_sim.building_defs[other.def_id]):
			break
		out.append(other.id)
	return out


func is_open(id: int) -> bool:
	return _opened.has(id)


## The ground of the building one looks into: middle x and z, half of its width and depth (0 = none is open).
func open_rect() -> Vector4:
	for id: int in _opened:
		var b: Building = _sim.buildings.buildings.get(id)
		if b:
			var r := Rect2(b.rect())
			var c := r.get_center()
			return Vector4(c.x, c.y, r.size.x * 0.5 + 0.4, r.size.y * 0.5 + 0.4)
	return Vector4.ZERO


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
		node = GardenNode.new() if def.garden else SpiceNode.new() if def.spice_beds else WoadNode.new() if def.woad_rows else OrchardNode.new() if def.orchard else OliveNode.new() if def.olive_trees else HopNode.new() if def.hops else VineNode.new() if def.vines else PigPenNode.new() if PigKeeping.pigs(def) else CowPastureNode.new() if CowKeeping.cows(def) else StudNode.new() if HorseKeeping.horses(def) else PastureNode.new() if def.pasture else FieldNode.new() if def.field else MeshInstance3D.new()
		if def.field:
			(node as FieldNode).setup(_sim, b)
		node.material_override = material
		add_child(node)
		_nodes[id] = node
	var progress := b.progress(_sim.tick)
	_shown_step[id] = floori(progress * 10.0)
	if def.field:
		(node as FieldNode).show_work(floorf(progress * 10.0) / 10.0)
		return
	node.mesh = BuildingModels.build(def, b, floorf(progress * 10.0) / 10.0)
	node.transform = BuildingModels.place(b)
	if b.adding:
		_show_annex(b, def)
	if b.done and not _far.has(id):
		var far := MeshInstance3D.new()
		far.mesh = BuildingModels.finished(def, b, false)
		far.material_override = node.material_override
		far.visibility_range_begin = FAR
		far.visibility_range_begin_margin = 3.0
		node.visibility_range_end = FAR
		node.visibility_range_end_margin = 3.0
		node.add_child(far)
		_far[id] = far
	if def.sails and b.done and not _sails.has(id):
		_add_sails(id)
	if def.pit and b.done and not _cranes.has(id):
		_add_crane(b, def)
	if def.crane and b.done and not _lifts.has(id):
		var lift := HarbourCraneView.new()
		add_child(lift)
		lift.transform = node.transform
		lift.setup(_sim, b, material)
		_lifts[id] = lift
	if def.slip and b.done and not _stocks.has(id):
		var stocks := BigShipOnStocks.new() if ShoreFace.yard(b).big else ShipOnStocks.new()
		add_child(stocks)
		stocks.transform = node.transform
		stocks.setup(_sim, b, def, material)
		_stocks[id] = stocks


## The moving parts of a crane on a quay (null = none).
func lift(id: int) -> HarbourCraneView:
	return _lifts.get(id)


## The field as it is drawn (null = not a finished field).
func field(id: int) -> FieldNode:
	return _nodes.get(id) as FieldNode


func shows(id: int) -> bool:
	return _nodes.has(id)


## Harbour cranes whose wheels turn now: they creak.
func turning_cranes() -> Dictionary[int, Vector3]:
	var out: Dictionary[int, Vector3] = {}
	for id: int in _lifts:
		if _lifts[id].turning():
			out[id] = _lifts[id].global_position + Vector3(0, 2.5, 0)
	return out


## Where cranes have put a load down since the last question.
func loads_down() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for id: int in _lifts:
		if _lifts[id].put_down():
			out.append(_lifts[id].load_at())
	return out


## Windmills at work, by building.
func turning_mills() -> Dictionary[int, Vector3]:
	var out: Dictionary[int, Vector3] = {}
	for id: int in _sails:
		var mill: Building = _sim.buildings.buildings.get(id)
		if mill and mill.status == ProductionSystem.Status.WORKING:
			out[id] = _sails[id].position
	return out


func _add_sails(id: int) -> void:
	var pivot := MeshInstance3D.new()
	pivot.mesh = WorkshopModels.sails()
	pivot.material_override = material
	add_child(pivot)
	pivot.transform = _nodes[id].transform * Transform3D(Basis.IDENTITY, WorkshopModels.sails_place())
	_sails[id] = pivot


func _add_crane(b: Building, def: BuildingDef) -> void:
	var ledge := QuarryModels.KNOLL_LEDGE
	if b.face:
		# the ground of the lower ledge where the blocks lie
		ledge = 0.0
		for u: int in range(3, 6):
			var p := RockFace.cell_at(b.rect(), b.rotation, u, 1)
			ledge = maxf(ledge, (_sim.region.height(p.x, p.y) - b.base_height) * RegionMap.HEIGHT_STEP)
	var crane := QuarryCrane.new()
	add_child(crane)
	crane.transform = _nodes[b.id].transform
	crane.setup(b, def, material, ledge, FAR)
	_cranes[b.id] = crane


## How hard a storm blows (0..1), for the smoke.
func set_gale(gale: float) -> void:
	_smoke_material.set_shader_parameter("gale", gale)


func _add_smoke() -> void:
	var puff := BoxMesh.new()
	puff.size = Vector3.ONE * 0.38
	_smoke_material.shader = SMOKE_SHADER
	puff.material = _smoke_material
	_smoke.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.use_custom_data = true
	_smoke.mesh = puff
	var node := MultiMeshInstance3D.new()
	node.multimesh = _smoke
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(_sim.region.size + 20, 100, _sim.region.size + 20))
	add_child(node)


## Windows shine where somebody is up in the dark, and chimneys smoke where there is a fire.
func _update_life() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var winter := _sim.calendar.season(_sim.tick) == 3
	var homes: Dictionary[int, bool] = {}
	for w: Dwelling in _sim.population.dwellings.values():
		if w.household_id > 0:
			homes[w.building_id] = true
	var gloomy := _sim.weather.level > 0.35
	var smoking: Array[int] = []
	for id: int in _nodes:
		var b: Building = _sim.buildings.buildings.get(id)
		if b == null or not b.done:
			continue
		var def: BuildingDef = _sim.building_defs.get(b.def_id)
		var home := homes.has(id)
		var shines := lit_material != null and (home and (home_lit(id, minute) or gloomy and id % 3 > 0) or b.workers > 0 and (minute >= 17 * 60 + 30 or def.watch and minute < 5 * 60 + 30) and minute < (24 * 60 if def.watch else TavernLife.CLOSE if def.tavern else BathLife.CLOSE if def.bath else 20 * 60))
		if def.id in [Garrison.BARRACKS, Garrison.CHAPEL, Garrison.ARMOURY]:
			shines = lit_material != null and minute >= 17 * 60 + 30 and minute < (Garrison.CANDLES if def.id == Garrison.CHAPEL else 22 * 60)
		var look := lit_material if shines else material
		if _nodes[id].material_override != look:
			_nodes[id].material_override = look
			if _far.has(id):
				_far[id].material_override = look
		if def.chimney and (home and home_fire(id, minute, winter) or b.status == ProductionSystem.Status.WORKING or def.id == Garrison.ARMOURY and _sim.garrison.has_at(id, Garrison.Does.DENTS) or def.id == Garrison.BARRACKS and (winter or minute >= 18 * 60 or minute < 7 * 60)):
			smoking.append(id)
	if smoking == _smoking:
		return
	_smoking = smoking
	_smoke.instance_count = smoking.size() * PUFFS
	for i: int in smoking.size():
		var b := _sim.buildings.buildings[smoking[i]]
		var top := _nodes[b.id].transform * BuildingModels.at(b, BuildingModels.chimney_top(_sim.building_defs[b.def_id]))
		for k: int in PUFFS:
			_smoke.set_instance_transform(i * PUFFS + k, Transform3D(Basis(Vector3.UP, k * 0.7), top))
			var own := absi(hash(Vector2i(b.id, k))) % 100 / 100.0
			_smoke.set_instance_custom_data(i * PUFFS + k, Color(fposmod(float(k) / PUFFS + b.id * 0.37, 1.0), own, 0, 0))


## Whether a family has its lamps lit: each goes to bed and gets up at its own time, some leave a candle burning.
static func home_lit(id: int, minute: int) -> bool:
	var own := absi(hash(Vector2i(id, 3)))
	var evening := minute >= 17 * 60 + 15 + own % 30 and minute < 21 * 60 + 40 + own % 80
	var morning := minute >= 5 * 60 + own % 50 and minute < 6 * 60 + 40
	var dark := minute < 6 * 60 or minute >= 18 * 60
	return evening or morning or (dark and own % 5 == 0)


## Whether they keep a fire: for cooking, and all day long in winter.
static func home_fire(id: int, minute: int, winter: bool) -> bool:
	var own := absi(hash(Vector2i(id, 5))) % 60
	return (minute >= 5 * 60 + own and minute < 8 * 60 + own) or (minute >= 11 * 60 + own and minute < 13 * 60 + own) \
		or (minute >= 16 * 60 + own and minute < 21 * 60 + own) or (winter and minute >= 5 * 60)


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
			var centre := b.middle()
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
	if _cranes.has(id):
		_cranes[id].queue_free()
		_cranes.erase(id)
	if _lifts.has(id):
		_lifts[id].queue_free()
		_lifts.erase(id)
	if _stocks.has(id):
		_stocks[id].queue_free()
		_stocks.erase(id)
	var mark: Label3D = _marks.get(id)
	if mark:
		mark.queue_free()
		_marks.erase(id)
	var node: MeshInstance3D = _nodes.get(id)
	if node:
		node.queue_free()
	if _annexes.has(id):
		_annexes[id].queue_free()
		_annexes.erase(id)
	_far.erase(id)
	_life_timer = 0.0
	_nodes.erase(id)
	_shown_step.erase(id)
	if node is FieldNode:
		# a field next to it may need its own fence now
		for other: int in _nodes:
			var b: Building = _sim.buildings.buildings.get(other)
			if b and b.done and _nodes[other] is FieldNode:
				(_nodes[other] as FieldNode).show_work(1.0)
