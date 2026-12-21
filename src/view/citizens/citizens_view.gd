class_name CitizensView
extends Node3D
## Draws everyone who is outside: two MultiMeshes (men, women) and one of boats for those crossing water.
## Positions are worked out from the planned walks every frame; people indoors are not drawn at all, and
## nobody is when the camera is far away. Children grow with age. Also the camp: tents and the campfire.

const SHADER := preload("res://assets/shaders/citizen.gdshader")
## Above this camera distance people are too small to see.
const MAX_DISTANCE := 150.0
const STEP_LENGTH := 1.5
const CHOP_SECONDS := 1.4
const BABY_SIZE := 0.42
const GROWN_CHILD_SIZE := 0.85

var rig: CameraRig
## How many figures were drawn in the last frame.
var shown := 0
var _sim: Simulation
var _clock: SimClock
var _people: Array[MultiMesh] = []
var _boats: MultiMesh
## Direction each person looks in (turning smoothly).
var _yaw: Dictionary[int, float] = {}
var _camp := Node3D.new()
var _camp_state := 0
var _wood: Material
var _flame: MeshInstance3D
var _fire_light: OmniLight3D


func setup(sim: Simulation, clock: SimClock, wood_material: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood_material
	var material := ShaderMaterial.new()
	material.shader = SHADER
	_people = [_multimesh(CitizenMeshes.person(false), material, true), _multimesh(CitizenMeshes.person(true), material, true)]
	_boats = _multimesh(CitizenMeshes.boat(), wood_material, false)
	add_child(_camp)


func _process(delta: float) -> void:
	if _sim == null:
		return
	_update_camp()
	var visible_now := rig == null or rig.distance < MAX_DISTANCE
	var counts: Array[int] = [0, 0]
	var boats := 0
	if visible_now:
		var time := _sim.tick + _clock.alpha() if _clock else float(_sim.tick)
		var turn := 1.0 - exp(-delta * 10.0)
		var chop := fmod(Time.get_ticks_msec() / 1000.0 / CHOP_SECONDS, 1.0) if _clock and not _clock.paused else 0.3
		var citizens := _sim.population.citizens
		for id: int in citizens:
			var c: Citizen = citizens[id]
			if not c.outside():
				_yaw.erase(id)
				continue
			var kind := 1 if c.female else 0
			var place := position_of(c, time)
			var yaw := place.w
			if _yaw.has(id):
				yaw = lerp_angle(_yaw[id], yaw, turn)
			_yaw[id] = yaw
			var pos := Vector3(place.x, place.y, place.z)
			var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size_of(c, time))
			var pose := 0.0
			if c.walk:
				if _on_water(pos):
					_grow(_boats, boats + 1)
					_boats.set_instance_transform(boats, Transform3D(Basis(Vector3.UP, yaw), pos))
					boats += 1
				else:
					pose = 1.0 + fmod(c.walk.progress(time) / STEP_LENGTH, 1.0)
			elif c.act == Citizen.Act.CHOP:
				pose = 3.0 + fmod(chop + (id % 7) / 7.0, 1.0)
			var mm := _people[kind]
			_grow(mm, counts[kind] + 1)
			mm.set_instance_transform(counts[kind], Transform3D(basis, pos))
			mm.set_instance_custom_data(counts[kind], look_of(c, pose))
			counts[kind] += 1
	for kind: int in 2:
		_people[kind].visible_instance_count = counts[kind]
	_boats.visible_instance_count = boats
	shown = counts[0] + counts[1]


## Where the person is (x, y, z in metres) and looks to (w, radians).
func position_of(c: Citizen, time: float) -> Vector4:
	var size := _sim.region.size
	# each keeps a little to their own side, so people do not walk inside each other
	var aside := Vector2((c.appearance_seed & 15) / 15.0 - 0.5, ((c.appearance_seed >> 4) & 15) / 15.0 - 0.5) * 0.5
	if c.walk == null:
		var at := Walk.centre(c.cell, size)
		var look := (c.appearance_seed % 628) / 100.0
		var work: Building = _sim.buildings.buildings.get(c.building_id)
		if c.act == Citizen.Act.CHOP and work and work.target >= 0:
			var to_tree := Walk.centre(work.target, size) - at
			return Vector4(at.x, _ground(at), at.y, atan2(to_tree.x, to_tree.y))
		return Vector4(at.x + aside.x, _ground(at), at.y + aside.y, look)
	var p := c.walk.progress(time)
	# two points a step apart: rounds the corners and gives the direction
	var last := c.walk.cells.size() - 1.0
	var back := c.walk.point(maxf(p - 0.45, 0.0), size)
	var front := c.walk.point(minf(p + 0.45, last), size)
	var pos := (back + front) * 0.5
	var i := clampi(floori(p), 0, c.walk.cells.size() - 1)
	var y0 := _ground(Walk.centre(c.walk.cells[i], size))
	var y1 := _ground(Walk.centre(c.walk.cells[mini(i + 1, c.walk.cells.size() - 1)], size))
	var dir := front - back
	return Vector4(pos.x + aside.x, lerpf(y0, y1, smoothstep(0.3, 0.7, p - i)), pos.y + aside.y, atan2(dir.x, dir.y))


## Children grow a little every day; grown-ups differ slightly in height.
func size_of(c: Citizen, time: float) -> float:
	if c.stage == Citizen.Stage.CHILD:
		var age := (time - c.birth_tick) / GameCalendar.MINUTES_PER_DAY / _sim.balance.childhood_days
		return lerpf(BABY_SIZE, GROWN_CHILD_SIZE, clampf(age, 0.0, 1.0))
	return 0.95 + ((c.appearance_seed >> 8) & 15) / 150.0


## The data for citizen.gdshader: clothes and hair picked once from the person's seed.
static func look_of(c: Citizen, pose: float) -> Color:
	var s := c.appearance_seed
	var hair := 5 if c.stage == Citizen.Stage.ELDER else (s >> 12) % 5
	return Color((s >> 16) % 8, (s >> 20) % 6 + 16 * ((s >> 24) % 4), hair, pose)


func _ground(at: Vector2) -> float:
	return maxf(_sim.region.height_m(floori(at.x), floori(at.y)), _sim.region.water_level_m() - 0.1)


func _on_water(pos: Vector3) -> bool:
	var x := floori(pos.x)
	var z := floori(pos.z)
	return _sim.region.in_bounds(x, z) and _sim.region.is_water(x, z)


func _multimesh(mesh: ArrayMesh, material: Material, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = custom
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	# fixed bounds: not worked out again each time somebody moves
	node.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(_sim.region.size + 4, 70, _sim.region.size + 4))
	add_child(node)
	return mm


## Room for at least n instances. Growing clears a MultiMesh, so what is there already is kept.
func _grow(mm: MultiMesh, n: int) -> void:
	if mm.instance_count >= n:
		return
	var old := mm.buffer
	mm.instance_count = maxi(32, mm.instance_count * 2)
	if not old.is_empty():
		var buffer := mm.buffer
		for i: int in old.size():
			buffer[i] = old[i]
		mm.buffer = buffer


# --- the camp -------------------------------------------------------------------------------------------------

func _update_camp() -> void:
	var tents := _sim.routine.tents
	var state := hash([_sim.routine.campfire, tents])
	if state != _camp_state:
		_camp_state = state
		for child: Node in _camp.get_children():
			child.queue_free()
		_flame = null
		_fire_light = null
		if not tents.is_empty() and _sim.routine.campfire >= 0:
			_build_camp(tents)
	if _flame and _clock and not _clock.paused:
		var t := Time.get_ticks_msec() / 1000.0
		var flicker := 1.0 + 0.12 * sin(t * 9.0) + 0.08 * sin(t * 23.0)
		_flame.scale = Vector3(1.0, flicker, 1.0)
		_fire_light.light_energy = 1.6 * flicker


func _build_camp(tents: Dictionary[int, int]) -> void:
	var fire := Walk.centre(_sim.routine.campfire, _sim.region.size)
	var at := Vector3(fire.x, _ground(fire), fire.y)
	_camp_mesh(CitizenMeshes.campfire(), _wood, at, 0.0)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	_flame = _camp_mesh(CitizenMeshes.flame(), glow, at, 0.0)
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("#ffb84a")
	_fire_light.omni_range = 9.0
	_fire_light.position = at + Vector3(0.0, 1.2, 0.0)
	_camp.add_child(_fire_light)
	var mesh := CitizenMeshes.tent()
	for family: int in tents:
		if tents[family] == _sim.routine.campfire:
			continue
		var p := Walk.centre(tents[family], _sim.region.size)
		_camp_mesh(mesh, _wood, Vector3(p.x, _ground(p), p.y), atan2(fire.x - p.x, fire.y - p.y))


func _camp_mesh(mesh: ArrayMesh, material: Material, at: Vector3, yaw: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_camp.add_child(node)
	return node
