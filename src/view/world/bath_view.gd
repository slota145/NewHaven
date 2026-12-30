class_name BathView
extends Node3D
## The hot spring (HotSpring): its water and steam, and the ring of boulders as long as nobody has built there. When the
## bathhouse stands over it, also what goes on in it: the hiss of the hot stones, the toy ship, the lantern, and where
## the guests (BathLife) are; CitizensView asks for that.

const FAR := 190.0
const PUFFS := 44
const HISSES := 18

var buildings: BuildingsView
var rig: CameraRig
var ears: SoundView
var _sim: Simulation
var _clock: SimClock
var _wild := MeshInstance3D.new()
var _wild_far := MeshInstance3D.new()
var _water := MeshInstance3D.new()
var _steam := MultiMesh.new()
var _steam_look := ShaderMaterial.new()
var _steam_node := MultiMeshInstance3D.new()
var _light := OmniLight3D.new()
var _things: Dictionary[StringName, MeshInstance3D] = {}
var _hiss := MultiMesh.new()
var _since: Dictionary[int, float] = {}
var _seconds := 0.0
## On the head of whoever sleeps, and how many frames ago CitizensView said so.
var _towel := Transform3D.IDENTITY
var _towel_age := 99
## What is drawn now: [origin of the spring, id of the house, whether it is finished].
var _state: Array = []


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	for far: bool in [false, true]:
		var m := MeshBuilder.new()
		BathModels.pool(m, not far, true)
		var node := _wild_far if far else _wild
		node.mesh = m.build()
		node.material_override = wood
		if far:
			node.visibility_range_begin = 90.0
		else:
			node.visibility_range_end = 90.0
		add_child(node)
	var look := ShaderMaterial.new()
	look.shader = preload("res://assets/shaders/hot_water.gdshader")
	_water.mesh = _surface()
	_water.material_override = look
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	_steam_look.shader = preload("res://assets/shaders/steam.gdshader")
	var puff := BoxMesh.new()
	puff.size = Vector3.ONE * 0.4
	puff.material = _steam_look
	_steam.transform_format = MultiMesh.TRANSFORM_3D
	_steam.use_custom_data = true
	_steam.mesh = puff
	_steam.instance_count = PUFFS
	_steam_node.multimesh = _steam
	_steam_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam_node.custom_aabb = AABB(Vector3(-9, -1, -9), Vector3(18, 14, 18))
	add_child(_steam_node)
	for what: StringName in [&"toy_ship", &"bath_towel", &"bath_drops"]:
		var m := MeshBuilder.new()
		BathWork.thing(m, what)
		var node := MeshInstance3D.new()
		node.mesh = m.build()
		node.material_override = wood
		node.visible = false
		add_child(node)
		_things[what] = node
	var cloud := MeshBuilder.new()
	BathWork.thing(cloud, &"bath_steam")
	_hiss.transform_format = MultiMesh.TRANSFORM_3D
	_hiss.mesh = cloud.build()
	_hiss.instance_count = HISSES
	_hiss.visible_instance_count = 0
	var hisses := MultiMeshInstance3D.new()
	hisses.multimesh = _hiss
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#f3f8fa")
	white.roughness = 1.0
	hisses.material_override = white
	hisses.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hisses.custom_aabb = AABB(Vector3(-10, -10, -10), Vector3(_sim.region.size + 20, 100, _sim.region.size + 20))
	add_child(hisses)
	_light.light_color = Color("#ffbe62")
	_light.omni_range = 9.5
	_light.visible = false
	add_child(_light)
	update(0.0)


## The water as a fan around its middle, which is the origin.
static func _surface() -> ArrayMesh:
	var m := MeshBuilder.new()
	var n := 32
	for i: int in n:
		var a := i * TAU / n
		var b := (i + 1) * TAU / n
		var last := 0.0
		for ring: float in [0.5, 1.06]:
			var p := Vector2.from_angle(a)
			var q := Vector2.from_angle(b)
			var from := [p * BathModels.shore(a), q * BathModels.shore(b)]
			for k: int in 2:
				from[k] = Vector3(from[k].x, 0, from[k].y)
			m.quad((from[0] as Vector3) * ring, (from[1] as Vector3) * ring, (from[1] as Vector3) * last, (from[0] as Vector3) * last, Vector3.UP, Color.WHITE)
			last = ring
	return m.build()


func _process(delta: float) -> void:
	if _sim == null:
		return
	update(delta if _clock == null or not _clock.paused else 0.0)


## Places of the plan of the bathhouse, in the world.
func frame() -> Transform3D:
	var b := _sim.spring.house()
	if b:
		return BuildingModels.within(b, Transform3D.IDENTITY)
	var middle := _sim.spring.middle()
	return Transform3D(Basis.IDENTITY, Vector3(middle.x - BathModels.POOL.x, _sim.spring.ground() * RegionMap.HEIGHT_STEP - BuildingModels.FLOOR_Y, middle.y - BathModels.POOL.y))


func update(delta: float) -> void:
	_seconds += delta
	visible = _sim.spring.exists()
	if not visible:
		return
	var b := _sim.spring.house()
	var state := [_sim.spring.origin, b.id if b else 0, b != null and b.done]
	if state != _state:
		_state = state
		_place(b)
	var middle := _water.position
	var near := rig == null or Vector2(middle.x - rig.target.x, middle.z - rig.target.z).length() < FAR
	_steam_node.visible = near
	_hiss.visible_instance_count = 0
	for node: MeshInstance3D in _things.values():
		node.visible = false
	_light.visible = false
	for id: int in _since.keys():
		if not _sim.bath.guests.has(id):
			_since.erase(id)
	if not near:
		return
	_steam_look.set_shader_parameter("gale", RainView.gale)
	_steam_look.set_shader_parameter("cold", [0.55, 0.0, 0.6, 1.0][_sim.calendar.season(_sim.tick)])
	if b and b.done:
		_life(b)


func _place(b: Building) -> void:
	var at := frame()
	_wild.visible = b == null
	_wild_far.visible = b == null
	_wild.transform = at
	_wild_far.transform = at
	var pool := Vector3(BathModels.POOL.x, BathModels.WATER, BathModels.POOL.y)
	_water.transform = _in(b, Transform3D(Basis.IDENTITY, pool)) if b else at * Transform3D(Basis.IDENTITY, pool)
	_steam_node.position = _water.position
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	for i: int in PUFFS:
		var from := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 2.1
		var p := Vector3(from.x, -0.12, from.y)
		var data := Color(float(i) / PUFFS, dice.randf(), dice.randf_range(0.28, 0.72), dice.randf_range(1.3, 3.4))
		if b and b.done and i % 4 == 3:
			# through the lantern on the roof
			var top := _in(b, Transform3D(Basis.IDENTITY, Vector3(BathModels.HALL.x, BathModels.LANTERN - 0.35, BathModels.HALL.z)))
			p = top.origin - _water.position
			data.b *= 0.85
		_steam.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), p))
		_steam.set_instance_custom_data(i, data)
	_steam.visible_instance_count = PUFFS
	if b:
		_light.position = _in(b, Transform3D(Basis.IDENTITY, Vector3(1.2, 3.0, 2.9))).origin


static func _in(b: Building, at: Transform3D) -> Transform3D:
	return BuildingModels.within(b, at)


func _life(b: Building) -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var night := PortLifeView.night_of(_sim)
	_light.visible = b.workers > 0 and BathLife.hours(minute) and night > 0.05
	_light.light_energy = 1.7 * night
	_towel_age += 1
	if _towel_age < 4:
		_show(&"bath_towel", _towel)
	var y := BathModels.WATER
	if _sim.bath.at_place(BathLife.CHILD):
		# round and round, blown at now and then
		var a := _seconds * 0.35 + 0.5 * sin(_seconds * 0.6)
		var at := BathWork.SHIP + Vector2(cos(a) * 0.5, sin(a) * 0.32)
		_show(&"toy_ship", _in(b, Transform3D(Basis.from_euler(Vector3(0.06 * sin(_seconds * 1.9), -a, 0.12 * sin(_seconds * 1.4))), Vector3(at.x, y + 0.015 * sin(_seconds * 1.7), at.y))))
	if not _sim.tavern.attended(b) or b.status != ProductionSystem.Status.WORKING:
		return
	var much := BathWork.hiss(_seconds)
	if much <= 0.0:
		return
	var stones := Vector3(BathModels.STOVE.x, BathModels.STOVE_TOP, BathModels.STOVE.z)
	var n := 0
	for i: int in HISSES:
		var t := fposmod(_seconds * 0.55 + i / float(HISSES), 1.0)
		var size := much * smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.55, 1.0, t)) * (0.45 + 0.3 * (i % 3))
		if size < 0.05:
			continue
		var way := Vector3(sin(i * 2.4) * (0.2 + 0.6 * t), 0.1 + t * 2.1, cos(i * 2.4) * (0.2 + 0.55 * t))
		_hiss.set_instance_transform(n, _in(b, Transform3D(Basis(Vector3.UP, i + t).scaled(Vector3.ONE * size), stones + way)))
		n += 1
	_hiss.visible_instance_count = n
	var p := BathWork.part(0, _seconds)
	if p > BathWork.POURED - BathWork.POURS + 0.01 and p < BathWork.POURED:
		_show(&"bath_drops", _in(b, Transform3D(Basis.IDENTITY, stones + Vector3(-0.3, 0.42 - 0.12 * fposmod(_seconds * 4.0, 1.0), 0))))


func _show(what: StringName, at: Transform3D) -> void:
	_things[what].visible = true
	_things[what].transform = at


# --- settlers -----------------------------------------------------------------------------------------------

## The part of the visit that is over, counted from when they came in.
func _gone(c: Citizen) -> float:
	var here := maxf(_sim.tick - _since.get(c.id, float(_sim.tick)), 0.0)
	return here / (here + _sim.bath.left(c))


func _share(c: Citizen) -> float:
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	if not _since.has(c.id):
		_since[c.id] = time
	return clampf((time - _since[c.id]) / float(BathLife.STEPS), 0.0, 1.0)


## Whether a guest is to be seen: those in the tub only while one looks into the house.
func shows(c: Citizen) -> bool:
	return not BathWork.indoors(_sim.bath.guests[c.id][1]) or _share(c) < 0.8 or buildings != null and buildings.is_open(_sim.bath.guests[c.id][0])


## Where a guest is (direction in w), and the pose.
func look(c: Citizen) -> Array:
	var b := _sim.bath.house_of(c)
	var place: int = _sim.bath.guests[c.id][1]
	var share := _share(c)  # first: it notes when they came
	var at := BathWork.seat(place, _gone(c))
	var pose := BathWork.guest_pose(place, _gone(c), _seconds)
	if share < 1.0:
		var way := BathWork.way(place)
		var p := TavernWork.along(way, share)
		at = Vector4(p.x, BathWork.height(Vector2(p.x, p.y)), p.y, p.z)
		pose = 1.0 + fposmod(share * TavernWork.length(way) / CitizensView.STEP_LENGTH, 1.0) * 0.998
	var there := _in(b, Transform3D(Basis(Vector3.UP, at.w), Vector3(at.x, at.y, at.z)))
	return [Vector4(there.origin.x, there.origin.y, there.origin.z, there.basis.get_euler().y), pose]


## A folded towel on the head of whoever sleeps in the water.
func towel(c: Citizen, head: Transform3D) -> void:
	if _sim.bath.guests[c.id][1] == BathLife.ASLEEP and _share(c) >= 1.0:
		_towel = head
		_towel_age = 0


## Where people talk in the water, for the sounds.
func murmur() -> Dictionary[int, Vector3]:
	var out: Dictionary[int, Vector3] = {}
	var b := _sim.bath.house()
	if b and _sim.bath.company() >= 2:
		out[b.id] = _water.position
	return out
