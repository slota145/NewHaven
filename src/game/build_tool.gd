class_name BuildTool
extends Node3D
## Placing buildings and picking them, for mouse and touch alike.
## While a building is chosen a see-through preview of it shows where it would stand, with the 1 m grid
## around it: footprint cells green when it can stand there, red with the reason when not.
## - mouse: the preview follows the cursor, a click places it
## - touch: drag the preview with a finger (the camera stays), or tap to move it there; a tap on the
##   preview itself (or the "Postaw" button) places it
## R rotates, F mirrors, Esc / right click cancels. Without a chosen building a tap selects the building under it.
## The tool only submits commands; the simulation decides.

## The hot spring, before anybody has built there; and: show it, that is where the bathhouse goes.
signal spring_tapped
signal engine_tapped(id: int)
signal spring_wanted
signal changed
signal selected(building_id: int)
## Somebody tapped the ship.
signal ship_tapped
## Somebody tapped one of our merchant or mail ships.
signal king_board_tapped
signal boat_tapped(id: int)
## The tap was on one of the people.
signal person_tapped(id: int)

const TAP_MAX_MOVE := 14.0
## Grid cells drawn around the footprint.
const GRID_RADIUS := 5
const NONE := Vector2i(-1, -1)
## A quarry looks for its place at a big rock this far around (m).
const ROCK_REACH := 12
## A shipyard looks for the shore this far around (m).
const SHORE_REACH := 10
const QUAY_REACH := 9
## The hut of fishers takes a place where its deck is over the water when there is one so near (m).
const DECK_REACH := 4

## Says who of the people is at a place on the screen (0 = nobody).
var person_at: Callable
var runner: SimRunner
## While roads are drawn, touches are not for this tool.
var roads: RoadTool
var fields: FieldTool
var woods: ForestTool
var engines: EngineTool
var guards: GuardTool
var camera: Camera3D
var def_id: StringName = &""
var rotation_q := 0
## The mirror image, for buildings that are not the same on both sides.
var flip := false
var origin := NONE
## Turned by the player to where no such place is: it stays as it is.
var _loose := false
var problem: BuildingSystem.Problem = BuildingSystem.Problem.NONE
## Extra line for the build bar (e.g. trees within a woodcutter's reach).
var hint := ""

var _preview := MeshInstance3D.new()
var _preview_material := StandardMaterial3D.new()
var _grid := MeshInstance3D.new()
var _grid_material := StandardMaterial3D.new()
var _press_pos := Vector2.ZERO
var _touches := Fingers.Held.new()
var _multi := false
## Finger dragging the preview: its touch index (-1 = none) and the offset from the cell under it.
var _drag_index := -1
var _drag_offset := Vector2i.ZERO
var _drag_moved := false
## A real mouse (hover events) is in use: the preview follows it, so a press never drags.
var _mouse_mode := false
var _last_hover := Vector2.ZERO


func _ready() -> void:
	for m: StandardMaterial3D in [_preview_material, _grid_material]:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_grid_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grid_material.render_priority = 1
	for mi: MeshInstance3D in [_preview, _grid]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
	_preview.material_override = _preview_material
	_grid.material_override = _grid_material


func active() -> bool:
	return def_id != &""


func start(p_def_id: StringName) -> void:
	def_id = p_def_id
	flip = flip and can_flip()
	origin = NONE
	_loose = false
	if _seeks_spring():
		# there is only one place for it
		_snap_spring(rotation_q + (4 if flip else 0))
		spring_wanted.emit()
		_refresh()
		return
	var centre := _cell_at(get_viewport().get_visible_rect().size * 0.5)
	if centre != NONE:
		_move_to(centre)
	_refresh()


func cancel() -> void:
	def_id = &""
	_drag_index = -1
	_refresh()


func rotate_building() -> void:
	if not active():
		return
	if _seeks_spring():
		_snap_spring((rotation_q + 1) % 4 + (4 if flip else 0))
		return
	var centre := _centre_cell()
	if (_seeks_rock() or _seeks_shore() or _seeks_quay()) and origin != NONE:
		# another side of the rock or bank that is near enough
		for k: int in range(1, 4):
			if _snap(centre, (rotation_q + k) % 4):
				return
	if _seeks_deck() and origin != NONE:
		for k: int in range(1, 4):
			var turn := (rotation_q + k) % 4
			if _snap_deck(centre, [turn + (4 if flip else 0), turn + (0 if flip else 4)]):
				return
		_loose = true
	rotation_q = (rotation_q + 1) % 4
	if origin != NONE:
		origin = NONE
		_move_to(centre)
	_refresh()


func can_flip() -> bool:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return def != null and def.flips()


## Swaps left and right.
func flip_building() -> void:
	if active() and can_flip():
		if _seeks_spring():
			_snap_spring(rotation_q + (0 if flip else 4))
			return
		if _seeks_deck() and origin != NONE:
			var other := 0 if flip else 4
			if _snap_deck(_centre_cell(), [rotation_q + other, (rotation_q + 1) % 4 + other, (rotation_q + 2) % 4 + other, (rotation_q + 3) % 4 + other]):
				return
			_loose = true
		flip = not flip
		_refresh()


## Places the building where the preview is; stays in building mode so more can be placed.
func confirm() -> void:
	if not active() or origin == NONE:
		return
	runner.simulation.submit(PlaceBuildingCommand.new(def_id, origin, rotation_q, flip))
	changed.emit()


func size() -> Vector2i:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return BuildingSystem.rotated_size(def, rotation_q) if def else Vector2i.ONE


func problem_text() -> String:
	return BuildingSystem.PROBLEM_TEXT.get(problem, "")


## For the camera input: does a touch starting here grab the preview?
func claims_touch(screen_pos: Vector2) -> bool:
	if not active() or origin == NONE or _mouse_mode:
		return false
	var cell := _cell_at(screen_pos)
	return cell != NONE and Rect2i(origin, size()).grow(1).has_point(cell)


func _process(_delta: float) -> void:
	if active() and origin != NONE:
		# the stock or the ground may change while the preview waits
		var p := runner.simulation.buildings.check(def_id, origin, rotation_q, flip)
		if p != problem:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if runner == null:
		return
	if (roads and roads.active()) or (fields and fields.active()) or (woods and woods.active()) or (engines and engines.active()) or (guards and guards.active()):
		_touches.clear()
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if t.position.distance_to(_last_hover) > 2.0:
				_mouse_mode = false
			_multi = _touches.press(t.index) > 1
			if not _multi:
				_drag_index = -1
				_press_pos = t.position
				if claims_touch(t.position):
					_drag_index = t.index
					_drag_offset = origin - _cell_at(t.position)
					_drag_moved = false
		else:
			var left := _touches.lift(t.index)
			if t.index == _drag_index:
				_drag_index = -1
				if not _drag_moved and not _multi:
					confirm()
			elif not _multi and t.position.distance_to(_press_pos) <= TAP_MAX_MOVE:
				_tap(t.position)
			if left == 0:
				_multi = false
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _drag_index and not _multi:
			if d.position.distance_to(_press_pos) > TAP_MAX_MOVE:
				_drag_moved = true
			var cell := _cell_at(d.position)
			if _drag_moved and cell != NONE:
				_move_to(cell + _drag_offset + _half())
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if m.button_mask == 0:
			_mouse_mode = true
			_last_hover = m.position
			if active():
				var cell := _cell_at(m.position)
				if cell != NONE:
					_move_to(cell)
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and active():
			cancel()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo or not active():
			return
		if k.physical_keycode == KEY_R:
			rotate_building()
		elif k.physical_keycode == KEY_F:
			flip_building()
		elif k.physical_keycode == KEY_ESCAPE:
			cancel()
		else:
			return
		get_viewport().set_input_as_handled()


## The tap is on the ship: near the line from its bow to its stern, up to its yards.
func _on_ship(screen_pos: Vector2) -> bool:
	var ship := runner.simulation.harbour.ship
	return ship != null and _near_ship(screen_pos, ship.pose(runner.simulation.tick), 9, [3.0, 6.0, 10.0])


func _boat_at(screen_pos: Vector2) -> int:
	for boat: Boat in runner.simulation.fleet.boats.values():
		if runner.simulation.fleet.has_sailors(boat) and boat.phase != Boat.Phase.AWAY and _near_ship(screen_pos, boat.pose(runner.simulation.tick), 5, [2.0, 5.0, 8.0]):
			return boat.id
	return 0


func _near_ship(screen_pos: Vector2, at: Vector3, half: int, heights: Array[float]) -> bool:
	if camera == null:
		return false
	var ahead := Vector3(sin(at.z), 0.0, cos(at.z))
	for y: float in heights:
		for k: int in range(-half, half + 1, 3 if half > 5 else 2):
			var p := Vector3(at.x, y, at.y) + ahead * k * (1.0 if y == heights[0] else 0.5)
			if not camera.is_position_behind(p) and camera.unproject_position(p).distance_to(screen_pos) \
					< camera.unproject_position(p).distance_to(camera.unproject_position(p + Vector3(0, 2.4 if half > 5 else 1.5, 0))):
				return true
	return false


func _tap(screen_pos: Vector2) -> void:
	if not active() and person_at.is_valid():
		var who: int = person_at.call(screen_pos)
		if who:
			person_tapped.emit(who)
			return
	if not active() and EngineTool.engine_at(runner.simulation, camera, screen_pos) >= 0:
		engine_tapped.emit(EngineTool.engine_at(runner.simulation, camera, screen_pos))
		return
	var cell := _cell_at(screen_pos)
	if cell == NONE:
		return
	if not active():
		if _on_ship(screen_pos):
			ship_tapped.emit()
		elif _boat_at(screen_pos):
			boat_tapped.emit(_boat_at(screen_pos))
		elif runner.simulation.region.index(cell.x, cell.y) in runner.simulation.commissions.cells():
			king_board_tapped.emit()
		elif runner.simulation.spring.exists() and runner.simulation.spring.house() == null and runner.simulation.spring.rect().has_point(cell):
			selected.emit(0)
			spring_tapped.emit()
		else:
			selected.emit(maxi(runner.simulation.buildings.at(cell), 0))  # a wall is no building
		return
	if _seeks_spring():
		if Rect2i(origin, size()).has_point(cell):
			confirm()
		return
	var before := origin
	_move_to(cell)
	if origin == before:
		confirm()


## Puts the preview so that the given cell is in its middle.
## A quarry goes to the nearest free place at a big rock by itself and turns its back to it, a shipyard to the shore.
## A fishers' hut with the shore at hand turns so that its deck is over the water.
func _move_to(cell: Vector2i) -> void:
	if _seeks_spring():
		return
	if _seeks_deck() and not _loose and _snap_deck(cell):
		return
	if not (_seeks_rock() or _seeks_shore() or _seeks_quay()) or not _snap(cell):
		_set_origin(cell - _half())


func _half() -> Vector2i:
	var s := size()
	@warning_ignore("integer_division")
	return Vector2i(s.x / 2, s.y / 2)


func _seeks_rock() -> bool:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return def != null and def.rock_cells > 0 and RockFace.applies(runner.simulation.region)


func _seeks_shore() -> bool:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return def != null and def.slip


func _seeks_quay() -> bool:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return def != null and def.at_edge()


func _seeks_spring() -> bool:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return def != null and def.bath and runner.simulation.spring.exists()


## Over the hot spring, this way round (quarter turns, + 4 when mirrored), or the next way for which there is room.
func _snap_spring(way: int) -> void:
	var sim := runner.simulation
	var def: BuildingDef = sim.building_defs[def_id]
	var best := way
	for k: int in 8:
		# first the other turns on the same side of the mirror
		var one := (way + k) % 4 + ((way / 4 + k / 4) % 2) * 4
		var found := sim.buildings.check(def_id, sim.spring.origin_for(def, one % 4, one > 3), one % 4, one > 3)
		if found == BuildingSystem.Problem.NONE or found == BuildingSystem.Problem.COST:
			best = one
			break
	rotation_q = best % 4
	flip = best > 3
	origin = NONE
	_set_origin(sim.spring.origin_for(def, rotation_q, flip))


func _seeks_deck() -> bool:
	var def: BuildingDef = runner.simulation.building_defs.get(def_id)
	return def != null and LandingStage.fits(def)


## ways: quarter turns, + 4 when mirrored; empty = all, the present one first.
func _snap_deck(cell: Vector2i, ways: Array[int] = []) -> bool:
	var sim := runner.simulation
	var spot := LandingStage.nearest(sim, sim.building_defs[def_id], cell, DECK_REACH, rotation_q, flip, ways)
	if spot.z < 0:
		return false
	_loose = false
	if spot.z % 4 != rotation_q or (spot.z >= 4) != flip:
		rotation_q = spot.z % 4
		flip = spot.z >= 4
		origin = NONE
	_set_origin(Vector2i(spot.x, spot.y))
	return true


func _snap(cell: Vector2i, only := -1) -> bool:
	var sim := runner.simulation
	var def: BuildingDef = sim.building_defs[def_id]
	var spot := HarbourCranes.nearest(sim, def, cell, QUAY_REACH, only) if def.at_edge() else ShoreFace.nearest(sim, def, cell, SHORE_REACH, only) if def.slip else RockFace.nearest(sim, def, cell, ROCK_REACH, only)
	if spot.z < 0:
		return false
	if spot.z != rotation_q:
		rotation_q = spot.z
		origin = NONE
	_set_origin(Vector2i(spot.x, spot.y))
	return true


func _set_origin(o: Vector2i) -> void:
	var map := runner.simulation.region
	var s := size()
	o = Vector2i(clampi(o.x, 0, maxi(map.size - s.x, 0)), clampi(o.y, 0, maxi(map.size - s.y, 0)))
	if o != origin:
		origin = o
		_refresh()


func _centre_cell() -> Vector2i:
	var s := size()
	@warning_ignore("integer_division")
	return origin + Vector2i(s.x / 2, s.y / 2)


func _refresh() -> void:
	if not active() or origin == NONE:
		_preview.visible = false
		_grid.visible = false
		changed.emit()
		return
	var sim := runner.simulation
	var def: BuildingDef = sim.building_defs.get(def_id)
	problem = sim.buildings.check(def_id, origin, rotation_q, flip)
	var ok := problem == BuildingSystem.Problem.NONE
	var s := size()
	var cells := BuildingSystem.cells_at(def, origin, rotation_q, sim.region.size, flip)
	var heights := sim.buildings.footing(def, cells) if not cells.is_empty() else sim.region.height_range(Rect2i(origin, s))
	var floor_level := BuildingSystem.level(def, heights)
	# the building itself, see-through (on steep ground: at the highest point)
	var b := Building.new()
	b.id = sim.buildings.next_id()  # so it looks like the one that will stand here
	b.def_id = def_id
	b.size = s
	b.rotation = rotation_q
	b.origin = origin
	b.flip = flip
	b.done = true
	BuildingSystem.outline(b, def, sim.region.size)
	b.ground_low = heights.x
	b.base_height = floor_level if floor_level >= 0 else heights.y
	if _seeks_rock():
		b.face = true
		b.base_height = RockFace.floor_of(sim.region, Rect2i(origin, s), rotation_q) - 1
		b.ground_low = b.base_height
	if def.slip:
		var site := ShoreFace.survey(sim, Rect2i(origin, s), rotation_q)
		if site.ground > 0:
			b.paved = site.paved
			b.base_height = site.ground - 1
			b.wet = site.wet
			b.over_water = site.ground - sim.region.water_level
	var quay := sim.buildings.quay_under(def, Rect2i(origin, s))
	if quay >= 0:
		b.quay = true
		b.base_height = quay
		b.ground_low = quay
	sim.buildings.add_stage(b, def)
	if not b.shape.is_empty():
		cells = b.shape
	_preview_material.no_depth_test = b.face or (def.slip and not b.paved)  # seen through the rock that will be cut away
	_preview.mesh = BuildingModels.build(def, b, 1.0, 1.0)
	var centre := Vector2(origin) + Vector2(s) * 0.5
	_preview.transform = Transform3D(Basis(Vector3.UP, rotation_q * PI * 0.5),
		Vector3(b.middle().x, b.base_height * RegionMap.HEIGHT_STEP + 0.02, b.middle().y))
	_preview_material.albedo_color = Color(1, 1, 1, 0.6) if ok else Color(1.0, 0.45, 0.4, 0.55)
	_preview.visible = true
	_grid.mesh = _grid_mesh(Rect2i(origin, s), cells, ok, b.body if LandingStage.fits(def) else Rect2i(origin, s))
	hint = ""
	if def.harvest == &"tree":
		var trees := sim.production.trees_in_radius(centre, def.work_radius)
		hint = "drzewa w zasięgu: %d" % trees
	elif def.harvest == ProductionSystem.BEES:
		hint = "sady i ogrody, którym pomogą pszczoły: %d" % Pollination.around(sim, centre, def.work_radius)
	elif def.harvest == &"fish":
		var g := FishingGrounds.find(sim, b, def.work_radius)
		hint = "%s: %d, miejsca z wędką: %d" % ["łódki przy pomoście" if g.stage else "łódki na brzegu" if g.boats else "łódki", g.boats, g.places.size()]
	elif ForageSystem.gathers(def):
		var plants := sim.forage.around(centre, def.work_radius)
		hint = "rośliny w zasięgu: %d, dojrzałych teraz: %d" % [plants.x, plants.y]
	elif Hunting.hunts_here(def):
		var near := sim.hunting.game_near(centre, def.work_radius)
		hint = "zwierzyna w zasięgu: %d" % near.x
	elif SeaFishing.fishes(def):
		var free := sim.fleet.boats.values().filter(func(boat: Boat) -> bool: return boat.home == 0 and not sim.fleet.has_sailors(boat)).size()
		hint = "wolne kutry: %d" % free
	if def.employs():
		hint += "%smiejsca pracy: %d (wolne ręce: %d)" % [" · " if hint != "" else "", def.workers,
			sim.workforce.unemployed()]
	if def.works() and not def.office:
		var way := sim.logistics.store_distance(sim.region.index(clampi(floori(centre.x), 0, sim.region.size - 1),
			clampi(floori(centre.y), 0, sim.region.size - 1)), sim.logistics.food_maker(def))
		if way >= 0.0:
			hint += " · do składu: %d m" % roundi(way)
	_grid.visible = true
	changed.emit()


## Cell outlines around the footprint (fading with distance) and the footprint filled: green where the
## building may stand, red on cells that stop it (water, bad ground, other buildings). Outside of dry it may stand in water.
func _grid_mesh(foot: Rect2i, cells: PackedInt32Array, ok: bool, dry: Rect2i) -> ArrayMesh:
	var sim := runner.simulation
	var map := sim.region
	var def: BuildingDef = sim.building_defs.get(def_id)
	var m := MeshBuilder.new()
	var area := foot.grow(GRID_RADIUS).intersection(Rect2i(0, 0, map.size, map.size))
	const W := 0.06
	for z: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if def and def.at_edge() and map.is_water(x, z) and not sim.roads.has_deck(map.index(x, z)):
				continue  # it belongs at the edge
			var y := maxf(map.surface_m(x, z), sim.roads.height_m(x, z)) + 0.06
			var inside := cells.has(map.index(x, z))
			var bad := _cell_blocks(def, x, z) and not (inside and map.is_water(x, z) and not dry.has_point(Vector2i(x, z)) and sim.buildings.at(Vector2i(x, z)) == 0)
			var dist := maxi(maxi(foot.position.x - x, x - foot.end.x + 1), maxi(foot.position.y - z, z - foot.end.y + 1))
			dist = maxi(dist, 0)
			var fade := 1.0 if inside else clampf(1.0 - dist / float(GRID_RADIUS + 1), 0.0, 1.0)
			if inside:
				var fill := Color(0.35, 0.95, 0.45, 0.32) if ok and not bad else Color(1.0, 0.3, 0.25, 0.42)
				m.quad(Vector3(x, y, z), Vector3(x + 1, y, z), Vector3(x + 1, y, z + 1), Vector3(x, y, z + 1), Vector3.UP, fill)
			elif bad:
				m.quad(Vector3(x, y, z), Vector3(x + 1, y, z), Vector3(x + 1, y, z + 1), Vector3(x, y, z + 1), Vector3.UP,
					Color(1.0, 0.3, 0.25, 0.25 * fade))
			var line := Color(1, 1, 1, (0.55 if inside else 0.4) * fade)
			_line(m, Vector3(x, y, z), Vector3(x + 1, y, z + W), line)
			_line(m, Vector3(x, y, z), Vector3(x + W, y, z + 1), line)
			if x == area.end.x - 1 or (inside and x == foot.end.x - 1):
				_line(m, Vector3(x + 1 - W, y, z), Vector3(x + 1, y, z + 1), line)
			if z == area.end.y - 1 or (inside and z == foot.end.y - 1):
				_line(m, Vector3(x, y, z + 1 - W), Vector3(x + 1, y, z + 1), line)
	if def and def.work_radius > 0:
		_ring(m, Vector2(foot.position) + Vector2(foot.size) * 0.5, def.work_radius)
	return m.build()


## The working radius: the cells on its edge, in warm yellow.
func _ring(m: MeshBuilder, centre: Vector2, radius: int) -> void:
	var map := runner.simulation.region
	for z: int in range(floori(centre.y) - radius - 1, floori(centre.y) + radius + 2):
		for x: int in range(floori(centre.x) - radius - 1, floori(centre.x) + radius + 2):
			if not map.in_bounds(x, z):
				continue
			var d := Vector2(x + 0.5, z + 0.5).distance_to(centre)
			if absf(d - radius) < 0.5:
				var y := map.surface_m(x, z) + 0.04
				m.quad(Vector3(x, y, z), Vector3(x + 1, y, z), Vector3(x + 1, y, z + 1), Vector3(x, y, z + 1),
					Vector3.UP, Color(1.0, 0.82, 0.3, 0.45))


func _line(m: MeshBuilder, lo: Vector3, hi: Vector3, color: Color) -> void:
	m.quad(Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
		Vector3.UP, color)


## A cell that no building of this kind can use: water, unbuildable ground or another building.
func _cell_blocks(def: BuildingDef, x: int, z: int) -> bool:
	if def and def.bath and runner.simulation.spring.exists() and runner.simulation.spring.rect().has_point(Vector2i(x, z)):
		return false
	var sim := runner.simulation
	var map := sim.region
	if def and (def.at_edge() or def.on_quay) and RoadSystem.is_quay(sim.roads.kinds.get(map.index(x, z), RoadSystem.Kind.NONE)):
		return sim.buildings.at(Vector2i(x, z)) != 0
	if (map.is_water(x, z) and not (def and def.slip)) or sim.buildings.at(Vector2i(x, z)) != 0 or sim.roads.has(map.index(x, z)):
		return true
	var tid := map.terrain_id(x, z)
	if def and (tid == &"rock" and (def.slip or def.rock_cells > 0) or tid == &"water" and def.slip):
		return false
	var tdef: TerrainDef = sim.terrain_defs.get(tid)
	return (tdef != null and not tdef.buildable) or (def != null and not def.allowed_terrain.is_empty()
		and tid not in def.allowed_terrain)


func _cell_at(screen_pos: Vector2) -> Vector2i:
	if camera == null:
		return NONE
	var p := TerrainPicker.pick(camera, screen_pos, runner.simulation.region)
	if p == Vector3.INF:
		return NONE
	return Vector2i(floori(p.x), floori(p.z))
