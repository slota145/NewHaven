class_name PortLifeView
extends Node3D
## The life of the harbour: the things of PortLayout, lanterns that shine at night, rowing boats rocking beside
## low decks, and gulls that circle, rest on posts and go to meet ships.

const GULL_SHADER := preload("res://assets/shaders/gull.gdshader")
const LIGHT_SHADER := preload("res://assets/shaders/lamp_light.gdshader")
const GLASS_SHADER := preload("res://assets/shaders/lamp_glass.gdshader")
## Radius of the pool of light (m), and how many lanterns nearest to the camera really light people and walls.
const POOL := 4.5
const REAL_LIGHTS := 4
const MAX_GULLS := 14
## Roofs they sit on in a storm, and how far from the port those may be (m).
const ROOFS := 6
const ROOF_REACH := 60.0
## Heights for the gulls (m): where new ones come from, trees, roofs, and the top of a ship.
const SKY := 16.0
## How far from the port or the first hut gulls still visit the deck of a fishers' hut (m).
const DECK_REACH := 35.0
const GULLS_AT_HUT := 3
const TREE := 5.5
const ROOF := 9.0
## So near a gull lets the player's figure come.
const SHY := 2.6
const SHIP_TOP := 21.5
## Waterline of the rowing boats above the surface of the sea as it is drawn (m).
const BOAT_ABOVE := 0.02

var rig: CameraRig
## To know where the lamplighter is (optional).
var citizens: CitizensView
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
## Their numbers in the round of the lamplighter (-1 = they burn by themselves), the round they are from, how many burn as it is
## shown, and whether the round of this evening has been planned.
var _lamp_no: Array[int] = []
var _tour: Array[Vector4i] = []
var _lit_shown := 0.0
var _evening := false
## The flame at the lamplighter's pole.
var _flame := OmniLight3D.new()
var _perches: Array[Vector3] = []
## So many of them belong to the port, the others to fishers' huts near it.
var _port_perches := 0
## In a storm the gulls sit on roofs: their places, from which number on they are in _perches, and the houses still to be looked at.
var _roofs: Array[Vector3] = []
var _first_roof := 0
var _houses: Array[Building] = []
var _hiding := false
## The player's own figure (INF = nobody walks).
var walker := Vector3.INF
var _lights: Array[OmniLight3D] = []
var _layout: PortLayout
var _centre := Vector3.ZERO
var _home := Vector3.ZERO
var _spread := 10.0
var _light_timer := 0.0
## The ships gulls fly around.
var _hulls: Array[Hull] = []
## Shipyards or their ships have changed.
var _fleet_changed := false
var _lamps_changed := false
## The huts of fishers with a lantern on their landing stage.
var _lit: Array[int] = []


## Where a ship is (x, z and its angle), and the oval around it that its hull, yards and bowsprit fit in.
class Hull:
	var pose := Vector3.ZERO
	var wide := 6.6
	var long := 14.5
	var ahead := 1.5
	var top := SHIP_TOP

	func _init(p_pose: Vector3) -> void:
		pose = p_pose

	## Below 1 = inside.
	func by(at: Vector3) -> float:
		var flat := Vector2(at.x - pose.x, at.z - pose.y)
		var front := Vector2(sin(pose.z), cos(pose.z))
		return Vector2(flat.dot(Vector2(front.y, -front.x)) / wide, (flat.dot(front) - ahead) / long).length()


static func _cutter(pose: Vector3, top: float, def: ShipDef = null) -> Hull:
	var h := Hull.new(pose)
	h.wide = def.half_width + 3.2 if def and def.big else 2.9
	h.long = def.half_long + 4.0 if def and def.big else 8.0
	h.ahead = 0.8
	h.top = top
	return h


class Gull:
	enum State { FLY, LAND, SIT, RISE }
	var state := State.FLY
	var angle := 0.0
	var radius := 10.0
	var height := 9.0
	## 1 or -1: which way round it circles.
	var way := 1.0
	var perch := -1
	## When it changes its mind (s).
	var change := 0.0
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	## The lowest it may fly here, following what is ahead of it.
	var safe := 0.0
	var yaw := 0.0
	var flap := 0.0
	## 0 in the air, 1 on its perch with folded wings.
	var folded := 0.0


func setup(sim: Simulation, ground: Material) -> void:
	_sim = sim
	_ground = ground
	sim.events.fleet_changed.connect(func() -> void: _fleet_changed = true)
	var built := func(id: int) -> void:
		var b: Building = sim.buildings.buildings.get(id)
		_fleet_changed = _fleet_changed or b == null or b.def_id == FisherModels.HUT
		_lamps_changed = _lamps_changed or b == null or b.def_id == FisherModels.HUT
	for of: Signal in [sim.events.building_completed, sim.events.building_removed, sim.events.building_changed]:
		of.connect(built)
	_shine.shader = GLASS_SHADER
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
	_flame.light_color = Color("#ffb055")
	_flame.omni_range = 4.0
	_flame.visible = false
	add_child(_flame)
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
	if _layout != _sim.harbour.layout or _tour != _sim.chores.tour or _lamps_changed and _stages() != _lit:
		_lamps_changed = false
		_layout = _sim.harbour.layout
		_build()
	elif _fleet_changed:
		_gather()
	_fleet_changed = false
	_lamps_changed = false
	if _lamps.is_empty() and gulls.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var night := night_of(_sim)
	_go_round(delta, night)
	_light_pools.visible = night > 0.01 or _evening and _lit_shown > 0.0
	_light_nearest(delta, night)
	for i: int in _boat_places.size():
		var phase := i * 2.1
		_boats.set_instance_transform(i, _boat_places[i] * boat_on_waves(_boat_places[i], now, phase))
	_hide()
	_fly(minf(delta, 0.1), now, night)


## The lanterns light up one after the other, as the lamplighter comes past.
func _go_round(delta: float, night: float) -> void:
	var chores := _sim.chores
	_evening = _sim.calendar.minute_of_day(_sim.tick) >= HarbourChores.PLAN and not _tour.is_empty()
	_lit_shown = move_toward(_lit_shown, chores.lit, delta * maxf(2.0, (chores.lit - _lit_shown) * 1.5)) if chores.lit >= _lit_shown else 0.0
	for m: ShaderMaterial in [_shine, _pools]:
		m.set_shader_parameter("night", night)
		m.set_shader_parameter("lit", _lit_shown)
		m.set_shader_parameter("evening", 1.0 if _evening else 0.0)
	var who: Citizen = _sim.population.citizens.get(chores.keeper)
	_flame.visible = who != null and who.act == Citizen.Act.LAMPS and citizens != null and citizens.heads.has(who.id)
	if _flame.visible:
		_flame.position = citizens.heads[who.id] + Vector3(0, 0.35, 0)
		_flame.light_energy = 0.35 + 0.5 * night


## How bright a lantern of that number is (0..1).
func glow(number: int, night: float) -> float:
	return night if number < 0 or not _evening else clampf(_lit_shown - number, 0.0, 1.0) * maxf(night, 0.35)


## 1 in the port, 0 far from it.
func how_near(at: Vector3) -> float:
	if _port_perches == 0:
		return 0.0
	return 1.0 - smoothstep(_spread * 0.8, _spread + 26.0, Vector2(at.x - _centre.x, at.z - _centre.z).length())


## What the waves do to a rowing boat that lies there (its own space), and how it sways by itself.
static func boat_on_waves(at: Transform3D, now: float, phase: float) -> Transform3D:
	var ride := Waves.ride(at.origin.x, at.origin.z, atan2(at.basis.z.x, at.basis.z.z), 1.3, 0.6)
	# in a storm the short waves are steeper than a boat can follow: it dances on top of them
	ride.origin.y += 0.27 * maxf(Waves.room(at.origin.x, at.origin.z) - 1.0, 0.0)
	return ride * boat_rocking(now, phase)


static func boat_rocking(now: float, phase: float) -> Transform3D:
	var much := 1.0 + 1.5 * RainView.gale
	return Transform3D(Basis(Vector3.BACK, sin(now * 1.3 + phase) * 0.055 * much) * Basis(Vector3.RIGHT, sin(now * 0.9 + phase) * 0.015),
		Vector3(sin(now * 0.5 + phase) * 0.06, sin(now * 1.1 + phase) * 0.02 * much, 0))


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
	_lamp_no.clear()
	_tour = _sim.chores.tour.duplicate()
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
		_glass_at(glass, at, _sim.chores.number_of(l))
		_lamps.append(at * PortMeshes.LAMP)
		_perches.append(foot + Vector3(0, PortMeshes.LANTERN_HEIGHT + 0.28, 0))
		_pool(pools, at * PortMeshes.LAMP, foot.y, _lamp_no[-1])
	for p: Vector4i in _layout.props:
		var at := HarbourWork.frame(_sim, p)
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
	_port_perches = _perches.size()
	_lit = _stages()
	for id: int in _lit:
		var b: Building = _sim.buildings.buildings[id]
		var at := FisherModels.lantern(b)
		m.append(PortMeshes.lantern(false), at)
		_glass_at(glass, at, -1)
		_lamps.append(at * PortMeshes.LAMP)
		_pool(pools, at * PortMeshes.LAMP, at.origin.y, -1)
	_static.mesh = m.build()
	_glass.mesh = glass.build()
	_light_pools.mesh = pools.build()
	_gather()


func _glass_at(m: MeshBuilder, at: Transform3D, number: int) -> void:
	var from := m.colors.size()
	m.append(PortMeshes.lamp_glass(), at)
	_lamp_no.append(number)
	for i: int in range(from, m.colors.size()):
		m.colors[i].a = (number if number >= 0 else 255) / 255.0


## Light on the cells around a lamp, each at its own height; weaker on the water below.
func _pool(m: MeshBuilder, lamp: Vector3, level: float, number: int) -> void:
	var map := _sim.region
	for z: int in range(floori(lamp.z - POOL), ceili(lamp.z + POOL)):
		for x: int in range(floori(lamp.x - POOL), ceili(lamp.x + POOL)):
			if not map.in_bounds(x, z):
				continue
			var cell := map.index(x, z)
			var wet := map.is_water(x, z) and not _sim.roads.has(cell)
			var y := map.water_level_m() - 0.02 if wet else _sim.roads.height_m(x, z) + 0.03
			var deck: Building = _sim.buildings.buildings.get(_sim.buildings.decks.get(cell, 0))
			if deck:
				# on the boards, not on the water below them
				wet = false
				y = 0.03 + (level if deck.stage.has(cell) else deck.base_height * RegionMap.HEIGHT_STEP + BuildingModels.FLOOR_Y)
			elif _sim.roads.is_stairs(cell) or y > level + 0.5:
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
					m.colors[start + k] = Color(b, (number if number >= 0 else 255) / 255.0, 1.0 if wet else 0.0)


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
		var which := _lamps.find(light.position)
		var goal := 1.3 * glow(_lamp_no[which] if which >= 0 else -1, night) if light.get_meta(&"on", false) else 0.0
		light.light_energy = move_toward(light.light_energy, goal, delta * 2.0)
		light.visible = light.light_energy > 0.02


# --- gulls ----------------------------------------------------------------------------------------------------

func _gather() -> void:
	_perches.resize(_port_perches)
	var decks := _decks()
	var alone := false
	var cells := _layout.views.keys()
	var sum := Vector2.ZERO
	for cell: int in cells:
		sum += Walk.centre(cell, _sim.region.size) / cells.size()
	if cells.is_empty():
		# without a port some live at a shipyard
		var yards := _sim.fleet.yards().filter(func(b: Building) -> bool: return b.done)
		if yards.is_empty() and decks.is_empty():
			gulls.clear()
			_flock.instance_count = 0
			return
		alone = yards.is_empty()
		sum = ProductionSystem.centre(decks[0]) if yards.is_empty() else ShoreFace.at(yards[0], 0.0, 9.0)
	_home = Vector3(sum.x, 0, sum.y)
	_spread = 10.0 if cells.is_empty() else 0.0
	for cell: int in cells:
		_spread += Walk.centre(cell, _sim.region.size).distance_to(sum) / cells.size()
	for b: Building in decks:
		# not to a hut at the other end of the land
		if ProductionSystem.centre(b).distance_to(sum) < _spread + DECK_REACH:
			_perches.append_array(FisherModels.perches(b))
	for t: CastleTower in _sim.walls.towers.list.values():
		if t.middle().distance_to(sum) < _spread + DECK_REACH:
			_perches.append_array(TowerModels.perches(t))
	_first_roof = _perches.size()
	_perches.append_array(_roofs)
	if gulls.is_empty():
		_centre = _home
	@warning_ignore("integer_division")
	var count := clampi((5 if cells.is_empty() else 3) + cells.size() / 12, 3, MAX_GULLS)
	if alone:
		count = GULLS_AT_HUT
	gulls.resize(mini(gulls.size(), count))
	while gulls.size() < count:
		var g := Gull.new()
		var i := gulls.size()
		g.angle = i * 2.4
		g.radius = 7.0 + (i * 5) % 9
		g.height = 9.0 + (i * 3) % 7
		g.way = 1.0 if i % 3 else -1.0
		g.change = Time.get_ticks_msec() / 1000.0 + i * 3.0
		g.at = _home + Vector3(cos(g.angle) * g.radius, SKY, sin(g.angle) * g.radius)
		g.safe = SKY
		gulls.append(g)
	for g: Gull in gulls:  # the posts may have changed
		if g.perch >= 0 and g.perch < _perches.size() and _perches[g.perch].distance_to(g.at) < 0.2 and g.state == Gull.State.SIT:
			continue
		g.perch = -1
		if g.state != Gull.State.FLY:
			g.state = Gull.State.RISE
	if _flock.mesh == null:
		_flock.mesh = PortMeshes.gull()
	_flock.instance_count = gulls.size()


## Fishers' huts with a deck, where gulls sit on the posts and look at the fish.
func _stages() -> Array[int]:
	var out: Array[int] = []
	for b: Building in _decks():
		if not b.stage.is_empty():
			out.append(b.id)
	return out


func _decks() -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in _sim.buildings.buildings.values():
		if b.def_id == FisherModels.HUT and b.done and AnnexModels.has(_sim.building_defs[b.def_id], b):
			out.append(b)
	return out


func gull_places() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g: Gull in gulls:
		out.append(g.at)
	return out


func _free_perch(g: Gull, seed_no: int) -> int:
	if _perches.is_empty():
		return -1
	var roofs := _perches.size() - _first_roof if _hiding else 0
	for i: int in 12:
		var p := absi(hash(Vector2i(seed_no, i))) % (roofs if roofs else _first_roof if _first_roof else _perches.size()) + (_first_roof if roofs else 0)
		var free := _perch_clear(p)
		for other: Gull in gulls:
			free = free and (other == g or other.perch != p)
		if free:
			return p
	return -1


## Before a storm the gulls look for a roof, one house after another; after it they are off again.
func _hide() -> void:
	var hides := RainView.gale > 0.25
	if hides != _hiding:
		_hiding = hides
		_roofs.clear()
		_houses.clear()
		if hides:
			for b: Building in _sim.buildings.buildings.values():
				if b.done and b.cells.is_empty() and ProductionSystem.centre(b).distance_to(Vector2(_home.x, _home.z)) < _spread + ROOF_REACH:
					_houses.append(b)
			_houses.sort_custom(func(a: Building, b: Building) -> bool:
				return ProductionSystem.centre(a).distance_squared_to(Vector2(_home.x, _home.z)) < ProductionSystem.centre(b).distance_squared_to(Vector2(_home.x, _home.z)))
			_houses.resize(mini(_houses.size(), ROOFS))
		_gather()
	elif not _houses.is_empty():
		var b: Building = _houses.pop_front()
		if _sim.buildings.buildings.has(b.id):
			_roofs.append_array(on_roof(BuildingModels.finished(_sim.building_defs[b.def_id], b, false), BuildingModels.place(b)))
		if _houses.is_empty():
			_gather()


## Up to three places on the highest parts of a building.
static func on_roof(mesh: ArrayMesh, at: Transform3D) -> Array[Vector3]:
	var flat: Array[Vector3] = []
	for s: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ids := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			ids = arrays[Mesh.ARRAY_INDEX]
		else:
			ids = PackedInt32Array(range(points.size()))
		for i: int in range(0, ids.size() - 2, 3):
			var a := points[ids[i]]
			var b := points[ids[i + 1]]
			var c := points[ids[i + 2]]
			var up := (b - a).cross(c - a)
			if absf(up.y) > 0.5 * up.length() and up.length() > 0.01:
				# near the upper edge, where nothing is above it
				var top := a if a.y > b.y and a.y > c.y else b if b.y > c.y else c
				flat.append(top.lerp((a + b + c) / 3.0, 0.12))
	flat.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	var out: Array[Vector3] = []
	var local: Array[Vector3] = []
	for p: Vector3 in flat:
		if local.size() == 3 or local.size() and p.y < local[0].y - 0.8:
			break
		if local.all(func(o: Vector3) -> bool: return o.distance_to(p) > 1.1):
			local.append(p)
			out.append(at * p + Vector3(0, 0.02, 0))
	return out


## No ship lies there or comes there now.
func clear_of_ships(at: Vector2) -> bool:
	for boat: Transform3D in _boat_places:
		var there := boat.affine_inverse() * Vector3(at.x, boat.origin.y, at.y)
		if absf(there.x) < 1.15 and absf(there.z) < 2.5:
			return false
	return _hulls.all(func(h: Hull) -> bool: return h.by(Vector3(at.x, 0, at.y)) >= 0.62)


func note_ships() -> void:
	_hulls.clear()
	var ship := _sim.harbour.ship
	if ship != null and ship.pose(_sim.tick).y < _sim.region.size + 60:
		_hulls.append(Hull.new(ship.pose(_sim.tick)))
	for boat: Boat in _sim.fleet.boats.values():
		_hulls.append(_cutter(boat.pose(_sim.tick), (14.5 if boat.phase == Boat.Phase.SLIDE else 11.5) + ShipLook.of(boat.kind).tall, _sim.fleet.def_of(boat.kind)))
	for b: Building in _sim.fleet.yards():
		if b.order and (b.order.stage > 0 or b.order.refits() and not b.order.waits):
			var at := ShoreFace.at(b, 0.0, ShoreFace.stocks(b, _sim.fleet.def_of(b.order.kind)))
			_hulls.append(_cutter(Vector3(at.x, at.y, b.rotation * PI * 0.5 + PI), 14.5 + ShipLook.of(b.order.kind).tall, _sim.fleet.def_of(b.order.kind)))


func _fly(delta: float, now: float, night: float) -> void:
	# they fly out to a ship under way and come in with it, and circle over a moored one
	var goal := _home
	var ship := _sim.harbour.ship
	note_ships()
	if ship != null and ship.pose(_sim.tick).y < _sim.region.size + 60:
		var pose := ship.pose(_sim.tick)
		if ship.phase != Ship.Phase.MOORED and pose.y < _sim.region.size + 40:
			goal = Vector3(pose.x, 0.0, pose.y)
	var feast := _sim.fleet.festive()
	for boat: Boat in _sim.fleet.boats.values():
		var pose := boat.pose(_sim.tick)
		if feast and boat.yard == feast.id and boat.phase <= Boat.Phase.REST:
			goal = Vector3(pose.x, 0.0, pose.y)
		elif goal == _home and pose.y < _sim.region.size + 40 and (boat.hold > 0 or SeaWork.stage(boat, _sim.tick).x > 0.0):
			goal = Vector3(pose.x, 0.0, pose.y)  # there is fish on board!
	for b: Building in _sim.fleet.yards():
		if b.order and b.order.stage > 0:
			var at := ShoreFace.at(b, 0.0, ShoreFace.stocks(b, _sim.fleet.def_of(b.order.kind)))
			if b == feast:
				goal = Vector3(at.x, 0.0, at.y)
	_centre = _centre.move_toward(goal, delta * 7.0)
	var wide := clampf(_spread / 14.0, 0.8, 2.2)
	if goal != _home:
		wide = 1.7  # around the whole ship
	for i: int in gulls.size():
		_move(gulls[i], i, delta, now, night, wide)
		var g := gulls[i]
		var flat := Vector2(g.speed.x, g.speed.z)
		var turn := 0.0
		if flat.length() > 0.4 and g.state != Gull.State.SIT:
			var yaw := lerp_angle(g.yaw, atan2(flat.x, flat.y), 1.0 - exp(-delta * 5.0))
			turn = wrapf(yaw - g.yaw, -PI, PI) / maxf(delta, 0.001)
			g.yaw = wrapf(yaw, -PI, PI)
		# beats its wings when it climbs, brakes or starts; glides otherwise
		var slow := 1.0 - clampf(flat.length() / 3.5, 0.0, 1.0)
		var effort := clampf(g.speed.y * 0.5 + slow + 0.6 * sin(now * 0.7 + i * 1.7), 0.0, 1.0)
		g.flap = lerpf(g.flap, effort, 1.0 - exp(-delta * 3.0))
		g.folded = move_toward(g.folded, 1.0 if g.state == Gull.State.SIT else 0.0, delta * 3.0)
		var wings := sin(now * 11.0 + i * 1.3) * g.flap * 0.75 + 0.08 * sin(now * 1.5 + i)
		var bank := clampf(-turn * 0.35, -0.5, 0.5)
		var basis := Basis(Vector3.UP, g.yaw) * Basis(Vector3.BACK, bank)
		_flock.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * 1.15), g.at))
		_flock.set_instance_custom_data(i, Color(wings, smoothstep(0.0, 1.0, g.folded), 0, 0))


## One step of a gull. It flies towards a point that circles, comes down to its post from above, and keeps out of
## everything solid: over decks, trees and roofs, around the ship.
func _move(g: Gull, i: int, delta: float, now: float, night: float, wide: float) -> void:
	var round_trip := g.radius * wide
	g.angle = fposmod(g.angle + g.way * delta * 5.5 / round_trip, TAU)
	var target := _centre + Vector3(cos(g.angle) * round_trip, g.height + sin(now * 0.4 + i) * 1.2, sin(g.angle) * round_trip * 0.8)
	var has_perch := g.perch >= 0 and g.perch < _perches.size() and _perch_clear(g.perch)
	var tired := night > 0.6 or now > g.change or _hiding
	if _hiding and g.state == Gull.State.SIT and g.perch < _first_roof and _first_roof < _perches.size():
		has_perch = false  # to a roof
	match g.state:
		Gull.State.FLY:
			if tired:
				g.perch = _free_perch(g, i * 31 + floori(now))
				g.change = now + 8.0
				if g.perch >= 0:
					g.state = Gull.State.LAND
		Gull.State.LAND:
			if not has_perch:
				g.state = Gull.State.RISE
			else:
				var post := _perches[g.perch]
				var far := Vector2(post.x - g.at.x, post.z - g.at.z).length()
				target = post + Vector3(0, minf(sqrt(maxf(far - 0.06, 0.0)) * 2.4, 8.0), 0)
				if g.at.distance_to(post) < 0.12:
					g.state = Gull.State.SIT
					g.at = post
					g.speed = Vector3.ZERO
					g.change = now + 10.0 + absi(hash(Vector2i(i, floori(now)))) % 20
		Gull.State.SIT:
			if not has_perch or (now > g.change and night < 0.4 and not _hiding):
				g.state = Gull.State.RISE
			else:
				g.at = _perches[g.perch]
				return
		Gull.State.RISE:
			target = g.at + Vector3(sin(g.yaw) * 0.6, 4.0, cos(g.yaw) * 0.6)
			if g.at.y > _clearance(g.at) + 0.5:
				g.state = Gull.State.FLY
				g.perch = -1
				g.change = now + 20.0 + absi(hash(Vector2i(i, floori(now)))) % 25
	# what is ahead decides how high it must be
	if g.state == Gull.State.FLY:
		var ahead := Vector3(g.speed.x, 0, g.speed.z)
		var need := maxf(_clearance(g.at), maxf(_clearance(g.at + ahead * 0.5), _clearance(g.at + ahead)))
		g.safe = need if need > g.safe else move_toward(g.safe, need, delta * 2.0)
		target.y = maxf(target.y, g.safe + 0.8)
	var way := target - g.at
	var pace := clampf(way.length() * 1.4 + 0.4, 0.5, 7.5) if g.state == Gull.State.LAND else minf(way.length() * 1.2, 7.5)
	if g.state == Gull.State.RISE:
		pace = 3.5
	var wanted := way.normalized() * pace
	if g.state == Gull.State.FLY and g.at.y < g.safe:
		wanted = Vector3(wanted.x * 0.5, 5.0, wanted.z * 0.5)  # first up
	g.speed = g.speed.lerp(wanted, 1.0 - exp(-delta * (6.0 if g.state == Gull.State.LAND else 2.5)))
	var before := g.at.y
	g.at += g.speed * delta
	for h: Hull in _hulls:
		_avoid_ship(g, h, delta, before >= h.top)
	# never into a deck, a wall or a tree
	if g.perch < 0 or Vector2(g.at.x - _perches[g.perch].x, g.at.z - _perches[g.perch].z).length() > 0.6:
		var solid := _solid(g.at) + 0.45
		if g.at.y < solid:
			g.at.y = minf(solid, g.at.y + delta * 8.0)
			g.speed.y = maxf(g.speed.y, 0.0)
			g.speed.x *= 0.8
			g.speed.z *= 0.8


## Top of what stands at the place: water, ground, deck, tree or roof (m).
func _solid(at: Vector3) -> float:
	var map := _sim.region
	var x := floori(at.x)
	var z := floori(at.z)
	if not map.in_bounds(x, z):
		return map.water_level_m()
	var cell := map.index(x, z)
	var h := maxf(_sim.roads.height_m(x, z), map.water_level_m())
	if map.has_tree(cell):
		h += TREE
	elif _sim.walls.has(cell):
		h = _sim.walls.towers.peak(cell, h) + 2.0  # the battlements
	elif _sim.buildings.occupancy[cell]:
		h += ROOF
	return h


## How high gulls fly over the place: also over lanterns, masts of flags and the trees around.
func _clearance(at: Vector3) -> float:
	var h := 0.0
	for d: Vector3 in [Vector3.ZERO, Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
		h = maxf(h, _solid(at + d))
	h += 1.2
	var cell := _sim.region.index(floori(at.x), floori(at.z)) if _sim.region.in_bounds(floori(at.x), floori(at.z)) else -1
	if cell >= 0 and _sim.roads.has_deck(cell):
		h += PortMeshes.LANTERN_HEIGHT
		if _flag.visible and Vector2(at.x - _flag.position.x, at.z - _flag.position.z).length() < 5.0:
			h = maxf(h, _flag.position.y + 1.2)
	return h


func _avoid_ship(g: Gull, ship: Hull, delta: float, above: bool) -> void:
	var inside := ship.by(g.at)
	if inside >= 1.15:
		return
	if above:
		g.at.y = maxf(g.at.y, ship.top)  # comes down only beside it
		return
	var out := Vector3(g.at.x - ship.pose.x, 0, g.at.z - ship.pose.y)
	out = out.normalized() if out.length() > 0.1 else Vector3.RIGHT
	# away from it, and along it, so nobody is stuck behind it
	var push := clampf((1.15 - inside) / 0.15, 0.0, 1.0)
	var inwards := minf(g.speed.dot(out), 0.0)
	g.speed -= out * inwards * push
	g.at += (out * 6.0 + Vector3(out.z, 0, -out.x) * 3.0 * g.way) * push * delta
	# and never into it, whatever pushes it there (a ship under way comes towards it as well)
	for step: int in 200:
		if ship.by(g.at) >= 1.0:
			break
		g.at += out * 0.1


## Nobody sits under the yards of a ship, or where the governor comes along.
func _perch_clear(p: int) -> bool:
	if _perches[p].distance_squared_to(walker) < SHY * SHY:
		return false
	return _hulls.all(func(h: Hull) -> bool: return h.by(_perches[p]) > 1.2)
