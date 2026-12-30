class_name FeastView
extends Node3D
## The harvest festival (HarvestFeast): a bonfire, tables with what there is in the store, a harvest wreath, lanterns and
## little flags. All of it appears bit by bit while the first guests set it up. Also says where each guest is and what they do:
## CitizensView asks for it in every frame. Everything comes from the simulation, so a loaded evening looks the same.

const LINEN := Color("#efe6d0", 0.0)
const WOOD := Color("#7a5232", 0.0)
const PALE := Color("#b98a55", 0.0)
const STRAW := Color("#d9ae4a", 0.0)
const FLAGS: Array[Color] = [Color("#b5412f", 0.0), Color("#efe6d0", 0.0), Color("#3f6fb0", 0.0), Color("#e0b23c", 0.0)]
const TOP := 0.78
const BENCH := 0.44
## Ticks of one song (once around the fire), and of the pause after it.
const SONG := 98.0
const PAUSE := 20.0
## Seconds of two beats of the music.
const STEP := 1.03
## Corners where the poles of the garlands stand.
const POLES: Array[Vector2] = [Vector2(-3.6, -4.9), Vector2(3.6, -4.9), Vector2(3.6, 4.9), Vector2(-3.6, 4.9)]
const FAR := 160.0
## A barrel stands on either side of the band.
const BARREL_AT := Vector2(2.45, -4.15)

## Beats since the song began, as it is heard (SoundView; -1 = silent: they keep time themselves).
var song := -1.0
var _sim: Simulation
var _clock: SimClock
var _wood: Material
var _glow: StandardMaterial3D
var _shown := Vector3i(-1, -1, -1)
var _parts: Array[Node3D] = []
var _flames: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _lamps: Node3D
var _sparks: CPUParticles3D
var _centre := Vector2.ZERO
var _dancing: Array[int] = []
var _dancing_at := -1


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.vertex_color_use_as_albedo = true
	_glow.vertex_color_is_srgb = true


func _process(_delta: float) -> void:
	if _sim == null:
		return
	var feast := _sim.feast
	var key := Vector3i(feast.place, feast.day_tick, hash([_foods(), feast.barrels]) if feast.place >= 0 else 0)
	if key != _shown:
		_shown = key
		_build()
	if feast.place < 0:
		return
	var share := float(feast.ready) / HarvestFeast.SET_UP
	for i: int in _parts.size():
		_parts[i].visible = share >= (i + 1.0) / (_parts.size() + 1.0)
	var burns := feast.burning()
	_light.visible = burns
	_lamps.visible = burns
	_sparks.emitting = burns and (_clock == null or not _clock.paused)
	_sparks.visible = burns
	var t := Time.get_ticks_msec() / 1000.0 if _clock == null or not _clock.paused else 0.0
	for i: int in _flames.size():
		_flames[i].visible = burns
		var f := 1.0 + 0.16 * sin(t * (7.0 + i * 2.3) + i * 2.0) + 0.07 * sin(t * 19.0 + i)
		_flames[i].scale = Vector3(1.0, f, 1.0)
		_flames[i].rotation.y = i * 1.9 + 0.12 * sin(t * 3.0 + i)
	_light.light_energy = 3.0 * (1.0 + 0.08 * sin(t * 9.0) + 0.05 * sin(t * 23.0))


# --- the guests ---------------------------------------------------------------------------------------------

## Metres above the sea at a point near the fire, smooth from cell to cell.
func _ground(at: Vector2) -> float:
	var p := at - Vector2(0.5, 0.5)
	var c := Vector2i(p.floor())
	var f := p - Vector2(c)
	var a := lerpf(_height(c), _height(c + Vector2i(1, 0)), smoothstep(0.35, 0.65, f.x))
	var b := lerpf(_height(c + Vector2i(0, 1)), _height(c + Vector2i.ONE), smoothstep(0.35, 0.65, f.x))
	return lerpf(a, b, smoothstep(0.35, 0.65, f.y))


func _height(c: Vector2i) -> float:
	var last := _sim.region.size - 1
	return _sim.region.height_m(clampi(c.x, 0, last), clampi(c.y, 0, last))


## The floor under a table: its highest cell.
func _table_floor(side: float) -> float:
	var best := -100.0
	for z: int in range(-2, 3):
		for x: int in range(-1, 2):
			best = maxf(best, _height(Vector2i((_centre + Vector2(side * HarvestFeast.TABLE_X + x, z)).floor())))
	return best


## Where the bonfire is.
func fire_at() -> Vector3:
	var at := Walk.centre(_sim.feast.place, _sim.region.size)
	return Vector3(at.x, _ground(at), at.y)


## Whether they play now, and how far (radians) the ring has gone round.
static func music(time: float) -> Vector2:
	var t := fposmod(time, SONG + PAUSE)
	var round_ := floori(time / (SONG + PAUSE))
	var way := 1.0 if round_ % 2 else -1.0
	# starts and ends slowly, all the way round, so the next song begins where this one ended
	return Vector2(1.0 if t < SONG else 0.0, way * TAU * smoothstep(0.0, SONG, t))


## Where a guest is (direction in w) and their pose.
func look(c: Citizen, time: float) -> Array:
	var feast := _sim.feast
	_centre = Walk.centre(feast.place, _sim.region.size)
	var slot: int = feast.guests[c.id]
	var role := HarvestFeast.role(slot)
	var off := HarvestFeast.spot(slot)
	var ms := Time.get_ticks_msec() / 1000.0 if _clock == null or not _clock.paused else 0.3
	# one turn of a pose is two beats
	var beat := fposmod(song * 0.5 if song >= 0.0 else ms / STEP, 1.0)
	var own := fposmod(ms / STEP + c.id * 0.31, 1.0)
	var playing := feast.begun and music(time).x > 0.0
	if feast.show_since() >= 0 and role != HarvestFeast.Role.TABLE and role != HarvestFeast.Role.MUSIC:
		# everybody looks up, a little towards the rockets
		var stands := _centre + off * (1.15 if role == HarvestFeast.Role.DANCE else 1.0)
		var way := FireworkView.RACK - off
		return [Vector4(stands.x, _ground(stands), stands.y, atan2(way.x, way.y)), PowderWork.ADMIRE + fposmod(ms / 3.6 + c.id * 0.37, 1.0) * 0.998]
	var pose := 0.0
	var up := 0.0
	var yaw := atan2(-off.x, -off.y)
	if feast.ready < HarvestFeast.SET_UP:
		# they lay the tables and pile up the wood
		var busy := Vector2.from_angle(slot * 2.4) * 1.6 if slot % 3 == 0 else Vector2((1 if slot % 2 else -1) * (HarvestFeast.TABLE_X - 1.15), (slot % 5 - 2) * 0.9)
		var there := _centre + busy
		return [Vector4(there.x, _ground(there), there.y, atan2(-busy.x, -busy.y) if slot % 3 == 0 else (PI * 0.5 if slot % 2 else -PI * 0.5)),
			(60.0 if slot % 3 == 0 else 9.0) + own * 0.99]
	match role:
		HarvestFeast.Role.MUSIC:
			if playing:
				pose = [74.0, 72.0, 78.0][slot] + beat * 0.99
		HarvestFeast.Role.DANCE:
			if feast.begun:
				_count_dancers()
				var n := maxi(_dancing.size(), 1)
				var angle := TAU * maxi(_dancing.find(c.id), 0) / n + music(time).y
				off = Vector2.from_angle(angle) * HarvestFeast.RING
				yaw = atan2(-off.x, -off.y)
				pose = (68.0 if playing else 70.0) + (beat if playing else own) * 0.99
				if playing:
					up = absf(sin(beat * TAU)) * 0.09
			elif c.id % 3 == 0:
				pose = 17.0 + own
		HarvestFeast.Role.TABLE:
			var side := signf(off.x)
			yaw = -side * PI * 0.5 if absf(off.x) > HarvestFeast.TABLE_X else side * PI * 0.5
			var drinks := (c.id + floori(time / 14.0)) % 3 == 0
			var here := _centre + off
			return [Vector4(here.x, _table_floor(side) + BENCH, here.y, yaw), 76.0 + (fposmod(ms / 3.4 + c.id * 0.37, 1.0) * 0.99 if drinks else 0.0)]
		HarvestFeast.Role.STAND:
			if playing:
				pose = 70.0 + (own if c.id % 4 else beat) * 0.99
			elif c.id % 4 == 0 and feast.begun:
				pose = 17.0 + own
			if feast.begun and c.id % 4 and c.stage != Citizen.Stage.CHILD and not feast.drinks().is_empty() and (c.id + floori(time / 26.0)) % 3 != 0:
				# a sip now and then, between the claps
				pose = BreweryWork.TASTE + fposmod(ms / 5.2 + c.id * 0.31, 1.0) * 0.99
	var at := _centre + off
	return [Vector4(at.x, _ground(at) + up, at.y, yaw), pose]


func _count_dancers() -> void:
	if _dancing_at != _sim.tick:
		_dancing_at = _sim.tick
		_dancing = _sim.feast.dancers()


# --- the things ---------------------------------------------------------------------------------------------

## Kinds of food in the store, for the tables.
func _foods() -> Array[StringName]:
	var out: Array[StringName] = []
	for good: StringName in _sim.balance.foods:
		if _sim.stockpile.amount(good) > 0:
			out.append(good)
	return out


func _build() -> void:
	for child: Node in get_children():
		child.queue_free()
	_parts.clear()
	_flames.clear()
	if _sim.feast.place < 0:
		return
	_centre = Walk.centre(_sim.feast.place, _sim.region.size)
	var at := Vector3(_centre.x, _ground(_centre), _centre.y)
	var foods := _foods()
	_add(_table(-1.0, foods), _side(-1.0))
	_add(_table(1.0, foods), _side(1.0))
	_add(_wood_pile(), at)
	_add(_poles(false), Vector3(_centre.x, 0, _centre.y))
	_add(_wreath(), Vector3(_centre.x, _ground(_centre + Vector2(0, -5.2)), _centre.y - 5.2))
	var side := -1.0
	for good: StringName in _sim.feast.drinks():
		var here := _centre + Vector2(side, 1.0) * BARREL_AT
		_node(_barrel(good).build(), _wood, Vector3(here.x, _ground(here), here.y))
		side = 1.0
	if _sim.feast.barrels.has(BlackPowder.GOOD):
		var rockets := _centre + FireworkView.RACK
		_node(FireworkView.rack().build(), _wood, Vector3(rockets.x, _ground(rockets), rockets.y))
	_lamps = _node(_poles(true).build(), _glow, Vector3(_centre.x, 0, _centre.y))
	for i: int in 8:
		var d := Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 7.0) * (0.42 + 0.1 * (i % 2))
		var flame := _node(_tongue(i), _glow, at + Vector3(d.x, 0.05, d.y))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)
	_light = OmniLight3D.new()
	_light.light_color = Color("#ffb04a")
	_light.omni_range = 15.0
	_light.position = at + Vector3(0, 2.4, 0)
	add_child(_light)
	_sparks = CPUParticles3D.new()
	_sparks.amount = 26
	_sparks.lifetime = 2.2
	_sparks.position = at + Vector3(0, 1.6, 0)
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparks.emission_sphere_radius = 0.45
	_sparks.direction = Vector3.UP
	_sparks.spread = 18.0
	_sparks.gravity = Vector3(0.15, 0.5, 0)
	_sparks.initial_velocity_min = 0.7
	_sparks.initial_velocity_max = 1.7
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.06
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color("#ffc05a")
	bit.material = hot
	_sparks.mesh = bit
	add_child(_sparks)


func _side(side: float) -> Vector3:
	return Vector3(_centre.x + side * HarvestFeast.TABLE_X, _table_floor(side), _centre.y)


func _add(m: MeshBuilder, at: Vector3) -> void:
	_parts.append(_node(m.build(), _wood, at))


func _node(mesh: ArrayMesh, material: Material, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.visibility_range_end = FAR
	add_child(node)
	return node


## A barrel on its trestle with a tap, and mugs on a stump beside it.
static func _barrel(good: StringName) -> MeshBuilder:
	var m := MeshBuilder.new()
	for z: float in [-0.24, 0.24]:
		for x: float in [-1.0, 1.0]:
			m.beam(Vector3(x * 0.3, -0.2, z), Vector3(x * 0.17, 0.5, z), 0.09, WOOD)
		m.box(Vector3(-0.3, 0.42, z - 0.05), Vector3(0.3, 0.5, z + 0.05), PALE, true)
	var cask := MeshBuilder.new()
	BreweryWork.thing(cask, StringName("cask_" + good))
	m.append(cask, Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.35), Vector3(0, 0.8, 0)))
	m.beam(Vector3(0, 0.62, 0.44), Vector3(0, 0.62, 0.58), 0.05, PALE)
	m.box(Vector3(-0.02, 0.64, 0.53), Vector3(0.02, 0.74, 0.57), WOOD, true)
	m.box(Vector3(-0.09, 0.0, 0.46), Vector3(0.09, 0.16, 0.64), PALE)
	m.box(Vector3(0.42, -0.2, -0.05), Vector3(0.78, 0.42, 0.3), WOOD)
	for i: int in 3:
		var at := Vector3(0.5 + 0.11 * i, 0.42, 0.04 + 0.1 * (i % 2))
		m.box(at + Vector3(-0.04, 0, -0.04), at + Vector3(0.04, 0.1, 0.04), PALE)
		m.box(at + Vector3(-0.036, 0.1, -0.036), at + Vector3(0.036, 0.125, 0.036), LINEN)
	return m


## A long table with a cloth, benches on both sides, jugs, mugs and food.
func _table(side: float, foods: Array[StringName]) -> MeshBuilder:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.42, TOP - 0.07, -2.0), Vector3(0.42, TOP, 2.0), PALE, true)
	m.box(Vector3(-0.44, TOP - 0.16, -1.86), Vector3(0.44, TOP + 0.012, 1.86), LINEN, true)
	m.box(Vector3(-0.445, TOP - 0.16, -1.87), Vector3(0.445, TOP - 0.11, 1.87), FLAGS[0], true)
	for z: float in [-1.7, 1.7]:
		for x: float in [-0.34, 0.24]:
			m.box(Vector3(x, -0.6, z - 0.06), Vector3(x + 0.1, TOP - 0.06, z + 0.06), WOOD)
	for s: float in [-0.72, 0.72]:
		m.box(Vector3(s - 0.15, BENCH - 0.07, -2.0), Vector3(s + 0.15, BENCH, 2.0), PALE, true)
		for z: float in [-1.6, 1.6]:
			m.box(Vector3(s - 0.11, -0.6, z - 0.05), Vector3(s + 0.11, BENCH - 0.07, z + 0.05), WOOD)
	var clay := Color("#b8623c", 0.0)
	for i: int in 8:
		var z := -1.68 + i * 0.48
		var x := 0.29 if i % 2 else -0.29
		m.box(Vector3(x - 0.045, TOP + 0.01, z - 0.045), Vector3(x + 0.045, TOP + 0.12, z + 0.045), PALE if i % 3 else clay)
	for z: float in [-1.0, 1.02]:
		m.box(Vector3(-0.09, TOP + 0.01, z - 0.09), Vector3(0.09, TOP + 0.24, z + 0.09), clay)
		m.box(Vector3(-0.055, TOP + 0.24, z - 0.055), Vector3(0.055, TOP + 0.33, z + 0.055), Color("#cf7a50", 0.0))
	# what the store has, in bowls; flowers and ears of grain in between
	for i: int in mini(foods.size(), 4):
		var good := foods[(i + (2 if side > 0.0 and foods.size() > 2 else 0)) % foods.size()]
		var at := Vector3(0.0, TOP + 0.05, -1.5 + i * 1.0 + (0.0 if i < 2 else 0.05))
		m.box(at + Vector3(-0.2, -0.04, -0.15), at + Vector3(0.2, 0.015, 0.15), WOOD)
		if good in ForageSystem.GOODS:
			ForageMeshes.heap(m, good, at + Vector3(0, 0.02, 0), Vector2(0.17, 0.12))
		elif good in Crops.KINDS:
			var from := m.colors.size()
			GardenModels.contents(m, good, at + Vector3(0, 0.05, 0), Vector2(0.17, 0.12))
			for k: int in range(from, m.colors.size()):
				m.colors[k].a = 0.0
		else:
			_dish(m, good, at)
	var middle := Vector3(0, TOP + 0.01, 0.0)
	m.box(middle + Vector3(-0.06, 0, -0.06), middle + Vector3(0.06, 0.12, 0.06), Color("#4b62a8", 0.0))
	for i: int in 5:
		var d := Vector2.from_angle(i * 1.256) * 0.09
		m.box(middle + Vector3(d.x - 0.02, 0.1, d.y - 0.02), middle + Vector3(d.x + 0.02, 0.34, d.y + 0.02), STRAW)
		m.box(middle + Vector3(d.x - 0.035, 0.28, d.y - 0.035), middle + Vector3(d.x + 0.035, 0.4, d.y + 0.035), [Color("#e3ac45", 0.0), FLAGS[0], FLAGS[2]][i % 3])
	return m


static func _dish(m: MeshBuilder, good: StringName, at: Vector3) -> void:
	match good:
		&"bread":
			for i: int in 3:
				var x := -0.12 + i * 0.12
				m.box(at + Vector3(x - 0.055, 0.0, -0.13), at + Vector3(x + 0.055, 0.09, 0.13), Color("#c98a45", 0.0))
				m.box(at + Vector3(x - 0.035, 0.09, -0.1), at + Vector3(x + 0.035, 0.115, 0.1), Color("#e0ab62", 0.0))
		&"fish":
			for i: int in 3:
				var z := -0.09 + i * 0.09
				m.box(at + Vector3(-0.17, 0.01, z - 0.03), at + Vector3(0.12, 0.07, z + 0.03), Color("#9fb4c0", 0.0))
				m.box(at + Vector3(0.12, 0.0, z - 0.04), at + Vector3(0.17, 0.08, z + 0.04), Color("#7f98a8", 0.0))
		_:
			m.box(at + Vector3(-0.13, 0.01, -0.09), at + Vector3(0.1, 0.16, 0.09), Color("#9c4f32", 0.0))
			m.box(at + Vector3(0.1, 0.05, -0.025), at + Vector3(0.21, 0.1, 0.025), LINEN)


## One tongue of the fire, thinner and brighter upwards; the one in the middle is the highest.
static func _tongue(i: int) -> ArrayMesh:
	var m := MeshBuilder.new()
	var colours: Array[Color] = [Color("#ffb23e"), Color("#ffc95a"), Color("#ffe08a"), Color("#fff2c0")]
	if i:
		colours.assign([Color("#c9441a"), Color("#e56a22"), Color("#f59432"), Color("#ffbd4c")])
	var high: float = 2.3 if i == 0 else [0.95, 1.35, 0.8, 1.15][i % 4]
	var wide := 0.34 if i == 0 else 0.2
	for k: int in 4:
		var w := wide * (1.0 - k * 0.23)
		var x := 0.05 * sin(k * 2.0 + i)
		m.box(Vector3(x - w, high * k * 0.25, -w), Vector3(x + w, high * (k + 1) * 0.25, w), colours[k], false, 0.94)
	return m.build()


static func _wood_pile() -> MeshBuilder:
	var m := MeshBuilder.new()
	for i: int in 12:
		var d := Vector2.from_angle(i * TAU / 12.0) * 1.15
		var r := 0.15 + 0.05 * (i % 3)
		var grey := 0.5 + 0.05 * (i % 4)
		m.box(Vector3(d.x - r, -0.25, d.y - r), Vector3(d.x + r, 0.18 + 0.05 * (i % 2), d.y + r), Color(grey, grey * 0.97, grey * 0.93, 0.0))
	m.box(Vector3(-0.95, -0.1, -0.95), Vector3(0.95, 0.04, 0.95), Color("#3d332b", 0.0))
	for i: int in 9:
		var d := Vector2.from_angle(i * TAU / 9.0 + 0.2)
		m.beam(Vector3(d.x * 0.78, 0.0, d.y * 0.78), Vector3(-d.x * 0.1, 1.5 + 0.12 * (i % 3), -d.y * 0.1), 0.15, Color("#6b4630", 0.0) if i % 2 else Color("#7d5638", 0.0))
	return m


## Four poles with ropes, little flags and lanterns between them; lit = only the lights of the lanterns.
func _poles(lit: bool) -> MeshBuilder:
	var m := MeshBuilder.new()
	for i: int in POLES.size():
		var a := POLES[i]
		var b := POLES[(i + 1) % POLES.size()]
		var ya := _ground(_centre + a)
		var yb := _ground(_centre + b)
		if not lit:
			m.box(Vector3(a.x - 0.06, ya - 0.3, a.y - 0.06), Vector3(a.x + 0.06, ya + 3.1, a.y + 0.06), WOOD)
			# a sheaf leans at its foot
			m.box(Vector3(a.x - 0.22, ya, a.y + 0.08), Vector3(a.x + 0.22, ya + 0.5, a.y + 0.44), STRAW)
			m.box(Vector3(a.x - 0.17, ya + 0.5, a.y + 0.12), Vector3(a.x + 0.17, ya + 0.6, a.y + 0.4), WOOD)
			m.box(Vector3(a.x - 0.28, ya + 0.6, a.y + 0.04), Vector3(a.x + 0.28, ya + 0.95, a.y + 0.48), Color("#e8bd5c", 0.0))
		var n := 12
		var before := Vector3.ZERO
		for k: int in n + 1:
			var u := float(k) / n
			var flat := a.lerp(b, u)
			var p := Vector3(flat.x, lerpf(ya, yb, u) + 3.0 - 2.2 * u * (1.0 - u), flat.y)
			if not lit and k > 0:
				m.beam(before, p, 0.03, LINEN)
			before = p
			if k == 0 or k == n:
				continue
			if k % 4 == 2:
				# lanterns
				if lit:
					m.box(p + Vector3(-0.09, -0.36, -0.09), p + Vector3(0.09, -0.12, 0.09), Color("#ffcf73"), true, 0.95)
				else:
					m.box(p + Vector3(-0.11, -0.12, -0.11), p + Vector3(0.11, -0.06, 0.11), WOOD, true)
					m.box(p + Vector3(-0.11, -0.41, -0.11), p + Vector3(0.11, -0.36, 0.11), WOOD, true)
					m.box(p + Vector3(-0.08, -0.36, -0.08), p + Vector3(0.08, -0.12, 0.08), Color("#d9c08a", 0.0), true)
			elif not lit:
				var c := FLAGS[(k + i) % FLAGS.size()]
				for row: int in 3:
					var w := 0.12 - row * 0.04
					var along := (Vector3(b.x - a.x, 0, b.y - a.y)).normalized()
					var half := along.abs() * w + Vector3(0.012, 0, 0.012)
					m.box(p - half + Vector3(0, -0.09 * (row + 1), 0), p + half + Vector3(0, -0.09 * row, 0), c, true)
	return m


## The harvest wreath on its pole: a crown of straw with ribbons.
static func _wreath() -> MeshBuilder:
	var m := MeshBuilder.new()
	m.box(Vector3(-0.07, -0.3, -0.07), Vector3(0.07, 3.7, 0.07), WOOD)
	for i: int in 16:
		var a := i * TAU / 16.0
		var p := Vector3(cos(a) * 0.55, 2.7, sin(a) * 0.55)
		m.box(p + Vector3(-0.13, -0.11, -0.13), p + Vector3(0.13, 0.11, 0.13), STRAW if i % 2 else Color("#e8bd5c", 0.0), true)
		if i % 4 == 0:
			# the hoops of the crown meet at the top
			for k: int in 5:
				var u := (k + 1) / 6.0
				var q := Vector3(cos(a) * 0.55 * cos(u * PI * 0.5), 2.7 + 0.8 * sin(u * PI * 0.5), sin(a) * 0.55 * cos(u * PI * 0.5))
				m.box(q - Vector3.ONE * 0.09, q + Vector3.ONE * 0.09, STRAW, true)
			m.box(p + Vector3(-0.07, 0.06, -0.07), p + Vector3(0.07, 0.2, 0.07), FLAGS[0], true)
		elif i % 4 == 2:
			m.box(p + Vector3(-0.045, -0.85, -0.02), p + Vector3(0.045, -0.1, 0.02), FLAGS[(i >> 2) % FLAGS.size()], true)
	m.box(Vector3(-0.12, 3.45, -0.12), Vector3(0.12, 3.75, 0.12), Color("#e8bd5c", 0.0), true)
	return m
