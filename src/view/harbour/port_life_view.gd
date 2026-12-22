class_name PortLifeView
extends Node3D
## The life of the harbour: the things of PortLayout, lanterns that shine at night, rowing boats rocking beside
## low decks, and gulls that circle, rest on posts and go to meet ships.

const GULL_SHADER := preload("res://assets/shaders/gull.gdshader")
const LIGHT_SHADER := preload("res://assets/shaders/lamp_light.gdshader")
## Radius of the pool of light (m), and how many lanterns nearest to the camera really light people and walls.
const POOL := 4.5
const REAL_LIGHTS := 4
const MAX_GULLS := 14
## How long landing or taking off takes (s).
const LANDING := 5.0
## Waterline of the rowing boats above the surface of the sea as it is drawn (m).
const BOAT_ABOVE := 0.02

var rig: CameraRig
var gulls: Array[Gull] = []

var _sim: Simulation
var _ground: Material
var _shine := ShaderMaterial.new()
var _pools := ShaderMaterial.new()
var _cloth := ShaderMaterial.new()
var _static := MeshInstance3D.new()
var _glass := MeshInstance3D.new()
var _light_pools := MeshInstance3D.new()
var _flag := MeshInstance3D.new()
var _boats := MultiMesh.new()
var _boat_places: Array[Transform3D] = []
var _flock := MultiMesh.new()
var _lamps: Array[Vector3] = []
var _perches: Array[Vector3] = []
var _lights: Array[OmniLight3D] = []
var _layout: PortLayout
var _centre := Vector3.ZERO
var _home := Vector3.ZERO
var _spread := 10.0
var _light_timer := 0.0


class Gull:
	var angle := 0.0
	var radius := 10.0
	var height := 9.0
	var speed := 0.6
	## 0 in the air, 1 on its perch.
	var down := 0.0
	var landing := false
	var perch := 0
	## When it changes its mind (s).
	var change := 0.0
	var at := Vector3.ZERO
	var yaw := 0.0
	var flap := 0.0


func setup(sim: Simulation, ground: Material) -> void:
	_sim = sim
	_ground = ground
	_shine.shader = ShipView.SHADER
	_shine.set_shader_parameter("water_y", -100.0)
	_cloth.shader = ShipView.SHADER
	_cloth.set_shader_parameter("wave", 0.09)
	_cloth.set_shader_parameter("water_y", -100.0)
	_pools.shader = LIGHT_SHADER
	_static.material_override = ground
	_glass.material_override = _shine
	_light_pools.material_override = _pools
	_light_pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flag.material_override = _cloth
	for node: MeshInstance3D in [_static, _glass, _light_pools, _flag]:
		add_child(node)
	var bounds := AABB(Vector3(-60, -5, -60), Vector3(sim.region.size + 120, 80, sim.region.size + 200))
	_boats.transform_format = MultiMesh.TRANSFORM_3D
	var boats := MultiMeshInstance3D.new()
	boats.multimesh = _boats
	boats.material_override = ground
	boats.custom_aabb = bounds
	add_child(boats)
	_flock.transform_format = MultiMesh.TRANSFORM_3D
	_flock.use_custom_data = true
	var flock := MultiMeshInstance3D.new()
	flock.multimesh = _flock
	var feathers := ShaderMaterial.new()
	feathers.shader = GULL_SHADER
	flock.material_override = feathers
	flock.custom_aabb = bounds
	add_child(flock)
	for i: int in REAL_LIGHTS:
		var light := OmniLight3D.new()
		light.light_color = Color("#ffb055")
		light.omni_range = 7.5
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	if _sim == null:
		return
	if _layout != _sim.harbour.layout:
		_layout = _sim.harbour.layout
		_build()
	if _lamps.is_empty() and gulls.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var night := night_of(_sim)
	_shine.set_shader_parameter("night", night)
	_pools.set_shader_parameter("night", night)
	_light_pools.visible = night > 0.01
	_light_nearest(delta, night)
	for i: int in _boat_places.size():
		var phase := i * 2.1
		_boats.set_instance_transform(i, _boat_places[i] * boat_rocking(now, phase))
	_fly(minf(delta, 0.1), now, night)


static func boat_rocking(now: float, phase: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, sin(now * 1.3 + phase) * 0.055) * Basis(Vector3.RIGHT, sin(now * 0.9 + phase) * 0.015),
		Vector3(sin(now * 0.5 + phase) * 0.06, sin(now * 1.1 + phase) * 0.04, 0))


## 0 by day, 1 at night: when lanterns burn.
static func night_of(sim: Simulation) -> float:
	var hours := sim.calendar.minute_of_day(sim.tick) / 60.0
	return maxf(1.0 - smoothstep(5.5, 7.0, hours), smoothstep(18.0, 19.5, hours))


# --- standing things ------------------------------------------------------------------------------------------

func _build() -> void:
	var m := MeshBuilder.new()
	var glass := MeshBuilder.new()
	var pools := MeshBuilder.new()
	_lamps.clear()
	_perches.clear()
	_flag.visible = false
	for l: Vector4i in _layout.lanterns:
		var out := Vector2i(l.z, l.w)
		var quay := RoadSystem.is_quay(_sim.roads.kinds[_sim.region.index(l.x, l.y)])
		var inward := 0.12 if quay else 0.39  # on a pier it replaces the post of the railing
		var foot := Vector3(l.x + 0.5 + out.x * inward, _sim.roads.height_m(l.x, l.y), l.y + 0.5 + out.y * inward)
		# the arm reaches over the deck
		var at := Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)), foot)
		m.append(PortMeshes.lantern(quay), at)
		glass.append(PortMeshes.lamp_glass(), at)
		_lamps.append(at * PortMeshes.LAMP)
		_perches.append(foot + Vector3(0, PortMeshes.LANTERN_HEIGHT + 0.28, 0))
		_pool(pools, at * PortMeshes.LAMP, foot.y)
	for p: Vector4i in _layout.props:
		var size := Vector2(3, 2) if p.w % 2 == 0 else Vector2(2, 3)
		var at := Transform3D(Basis(Vector3.UP, p.w * PI * 0.5), Vector3(p.x + size.x * 0.5, _sim.roads.height_m(p.x, p.y), p.y + size.y * 0.5))
		m.append(PortMeshes.prop(p.z), at)
		if p.z == PortLayout.Prop.MONUMENT:
			_flag.mesh = ShipMesh.flag()
			_flag.transform = Transform3D(Basis(Vector3.UP, 0.6), at * PortMeshes.FLAG_POLE)
			_flag.visible = true
	for p: Vector4i in _layout.small:
		var turn := (absi(hash(Vector2i(p.x, p.y))) % 4) * PI * 0.5
		m.append(PortMeshes.small(p.z), Transform3D(Basis(Vector3.UP, turn), Vector3(p.x + 0.5, _sim.roads.height_m(p.x, p.y), p.y + 0.5)))
	_place_boats(m)
	for cell: int in _layout.views:
		var at := Walk.centre(cell, _sim.region.size)
		var d := _layout.views[cell]
		if (floori(at.y) if d.x != 0 else floori(at.x)) % 4 == 2:
			# posts of piers and bollards of quays
			var quay := RoadSystem.is_quay(_sim.roads.kinds[cell])
			var top := _sim.roads.height_m(floori(at.x), floori(at.y))
			var deep := _sim.region.water_level_m() - _sim.region.height_m(floori(at.x) + d.x, floori(at.y) + d.y) >= HarbourView.SHIP_DEPTH
			if quay and deep:
				_perches.append(Vector3(at.x + d.x * 0.07, top + 0.78, at.y + d.y * 0.07))
			elif not quay:
				_perches.append(Vector3(at.x + d.x * 0.4, top + (0.72 if deep else 1.22), at.y + d.y * 0.4))
	_static.mesh = m.build()
	_glass.mesh = glass.build()
	_light_pools.mesh = pools.build()
	_gather()


## Light on the cells around a lamp, each at its own height; weaker on the water below.
func _pool(m: MeshBuilder, lamp: Vector3, level: float) -> void:
	var map := _sim.region
	for z: int in range(floori(lamp.z - POOL), ceili(lamp.z + POOL)):
		for x: int in range(floori(lamp.x - POOL), ceili(lamp.x + POOL)):
			if not map.in_bounds(x, z):
				continue
			var cell := map.index(x, z)
			var wet := map.is_water(x, z) and not _sim.roads.has(cell)
			var y := map.water_level_m() - 0.02 if wet else _sim.roads.height_m(x, z) + 0.03
			if _sim.roads.is_stairs(cell) or y > level + 0.5:
				continue
			for i: int in 4:
				var a := Vector2(x + (i % 2) * 0.5, z + (i >> 1) * 0.5)
				var corners: Array[Vector2] = [a, a + Vector2(0.5, 0), a + Vector2(0.5, 0.5), a + Vector2(0, 0.5)]
				if (a + Vector2(0.25, 0.25)).distance_to(Vector2(lamp.x, lamp.z)) > POOL + 0.3:
					continue
				var start := m.vertices.size()
				m.quad(Vector3(corners[0].x, y, corners[0].y), Vector3(corners[1].x, y, corners[1].y), Vector3(corners[2].x, y, corners[2].y),
					Vector3(corners[3].x, y, corners[3].y), Vector3.UP, Color.BLACK)
				for k: int in 4:
					var b := clampf(1.0 - corners[k].distance_to(Vector2(lamp.x, lamp.z)) / POOL, 0.0, 1.0)
					m.colors[start + k] = Color(b, 0, 1.0 if wet else 0.0)


func _place_boats(m: MeshBuilder) -> void:
	_boat_places.clear()
	for b: Vector4i in _layout.boats:
		var out := Vector2(b.z, b.w)
		var side := Vector2(absi(b.w), absi(b.z))
		var middle := Vector2(b.x + 0.5, b.y + 0.5) + side * 1.5 + out * 1.45
		var turn := atan2(side.x, side.y) + (PI if absi(hash(Vector2i(b.x, b.y))) % 2 else 0.0)
		var at := Transform3D(Basis(Vector3.UP, turn), Vector3(middle.x, _sim.region.water_level_m() - 0.1 + BOAT_ABOVE, middle.y))
		_boat_places.append(at)
		# tied to the edge with a slack rope from the bow
		var from := at * Vector3(0, 0.66, 1.82)
		var edge := Vector2(b.x + 0.5, b.y + 0.5) + out * 0.68 + side * (2.6 if (from.x - middle.x) * side.x + (from.z - middle.y) * side.y > 0.0 else 0.4)
		var to := Vector3(edge.x, _sim.roads.height_m(b.x, b.y) + 0.1, edge.y)
		var last := from
		for i: int in 5:
			var k := (i + 1) / 5.0
			var p := from.lerp(to, k) - Vector3(0, 0.6 * k * (1.0 - k), 0)
			m.beam(last, p, 0.07, PortMeshes.ROPE)
			last = p
		# over the edge to a ring in the deck
		var ring := Vector3(to.x - out.x * 0.7, to.y - 0.06, to.z - out.y * 0.7)
		m.beam(to, ring, 0.07, PortMeshes.ROPE)
		m.box(ring - Vector3(0.09, 0.05, 0.09), ring + Vector3(0.09, 0.07, 0.09), PortMeshes.IRON)
	if _boats.mesh == null and not _boat_places.is_empty():
		_boats.mesh = PortMeshes.rowboat().build()
	_boats.instance_count = _boat_places.size()


## A few real lights where the camera looks: they also reach people, walls and boats.
func _light_nearest(delta: float, night: float) -> void:
	_light_timer -= delta
	if _light_timer <= 0.0:
		_light_timer = 0.4
		var target := rig.target if rig else _home
		var near := _lamps.duplicate()
		near.sort_custom(func(a: Vector3, b: Vector3) -> bool:
			return a.distance_squared_to(target) < b.distance_squared_to(target))
		for i: int in REAL_LIGHTS:
			var there := i < near.size()
			_lights[i].set_meta(&"on", there)
			if there and _lights[i].position != near[i] and not near.slice(0, REAL_LIGHTS).has(_lights[i].position):
				_lights[i].position = near[i]
				_lights[i].light_energy = 0.0
		# each lamp once
		var used: Array[Vector3] = []
		for light: OmniLight3D in _lights:
			if used.has(light.position):
				for p: Vector3 in near.slice(0, REAL_LIGHTS):
					if not used.has(p) and not _lights.any(func(l: OmniLight3D) -> bool: return l.position == p):
						light.position = p
						light.light_energy = 0.0
						break
			used.append(light.position)
	for light: OmniLight3D in _lights:
		var goal := 1.3 * night if light.get_meta(&"on", false) else 0.0
		light.light_energy = move_toward(light.light_energy, goal, delta * 2.0)
		light.visible = light.light_energy > 0.02


# --- gulls ----------------------------------------------------------------------------------------------------

func _gather() -> void:
	var cells := _layout.views.keys()
	if cells.is_empty():
		gulls.clear()
		_flock.instance_count = 0
		return
	var sum := Vector2.ZERO
	for cell: int in cells:
		sum += Walk.centre(cell, _sim.region.size)
	sum /= cells.size()
	_home = Vector3(sum.x, 0, sum.y)
	_spread = 0.0
	for cell: int in cells:
		_spread += Walk.centre(cell, _sim.region.size).distance_to(sum) / cells.size()
	if gulls.is_empty():
		_centre = _home
	@warning_ignore("integer_division")
	var count := clampi(3 + cells.size() / 12, 3, MAX_GULLS)
	gulls.resize(mini(gulls.size(), count))
	while gulls.size() < count:
		var g := Gull.new()
		var i := gulls.size()
		g.angle = i * 2.4
		g.radius = 7.0 + (i * 5) % 9
		g.height = 7.0 + (i * 3) % 7
		g.speed = (0.42 + 0.05 * (i % 4)) * (1.0 if i % 3 else -1.0)
		g.change = i * 3.0
		g.at = _home + Vector3(cos(g.angle), 0, sin(g.angle)) * g.radius
		gulls.append(g)
	for i: int in gulls.size():
		gulls[i].perch = _free_perch(gulls[i], i)
	if _flock.mesh == null:
		_flock.mesh = PortMeshes.gull()
	_flock.instance_count = gulls.size()


func _free_perch(g: Gull, seed_no: int) -> int:
	if _perches.is_empty():
		return -1
	for i: int in 6:
		var p := absi(hash(Vector2i(seed_no, i))) % _perches.size()
		var free := true
		for other: Gull in gulls:
			free = free and (other == g or other.perch != p)
		if free:
			return p
	return -1


func _fly(delta: float, now: float, night: float) -> void:
	# they fly out to a ship under way and come in with it
	var goal := _home
	var ship := _sim.harbour.ship
	if ship and ship.phase != Ship.Phase.MOORED:
		var at := ship.pose(_sim.tick)
		if at.y < _sim.region.size + 40:
			goal = Vector3(at.x, 6.0, at.y)
	_centre = _centre.move_toward(goal, delta * 7.0)
	var wide := clampf(_spread / 14.0, 0.7, 2.2)
	for i: int in gulls.size():
		var g := gulls[i]
		if now > g.change and (g.down == 0.0 or g.down == 1.0):
			g.landing = not g.landing
			g.change = now + (12.0 if g.landing else 25.0) + absi(hash(Vector2i(i, floori(now)))) % 20
			if g.landing:
				g.perch = _free_perch(g, i * 31 + floori(now))
		var rest := (g.landing or night > 0.6) and g.perch >= 0 and g.perch < _perches.size()
		g.down = move_toward(g.down, 1.0 if rest else 0.0, delta / LANDING)
		g.angle = fposmod(g.angle + g.speed * delta * lerpf(1.0, 0.4, g.down), TAU)
		var air := _centre + Vector3(cos(g.angle) * g.radius * wide, g.height + sin(now * 0.4 + i) * 1.2, sin(g.angle) * g.radius * wide * 0.75)
		var to := air
		if g.down > 0.0 and g.perch >= 0 and g.perch < _perches.size():
			to = air.lerp(_perches[g.perch], smoothstep(0.0, 1.0, g.down))
		var move := to - g.at
		g.at = to
		if move.length() > 0.2 * delta and g.down < 1.0:
			g.yaw = lerp_angle(g.yaw, atan2(move.x, move.z), 1.0 - exp(-delta * 6.0))
		var climbing := move.y / maxf(delta, 0.001)
		# beats its wings when it climbs, starts or lands; glides otherwise
		var effort := clampf(climbing * 0.5 + (0.9 if g.down > 0.05 and g.down < 0.98 else 0.0) + 0.6 * sin(now * 0.7 + i * 1.7), 0.0, 1.0)
		g.flap = lerpf(g.flap, effort, 1.0 - exp(-delta * 3.0))
		var wings := sin(now * 11.0 + i * 1.3) * g.flap * 0.75 + 0.08 * sin(now * 1.5 + i)
		var bank := -signf(g.speed) * 0.3 * (1.0 - g.down)
		var basis := Basis(Vector3.UP, g.yaw) * Basis(Vector3.BACK, bank)
		_flock.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * 1.15), g.at))
		_flock.set_instance_custom_data(i, Color(wings, smoothstep(0.93, 1.0, g.down), 0, 0))
