class_name BirdsView
extends Node3D
## Birds of the land: they sit on trees, fly from one to another, and peck on the ground until somebody comes near.
## When a woodcutter starts on a tree, sometimes a bird or a whole flock bursts out of it. In autumn and
## spring wild geese pass over in a wedge. Only decoration around the camera: the simulation knows nothing of them.

const SHADER := preload("res://assets/shaders/gull.gdshader")
## Birds live this near to what the camera looks at; those farther than LOST are forgotten.
const NEAR := 34.0
const LOST := 75.0
const MAX_BIRDS := 22
const MAX_ALL := 60
## Of a hundred trees: from how many a flock flies out, and from how many one or two birds.
const FLOCK_CHANCE := 22
const BIRD_CHANCE := 38
const SCARE := 3.2
## Crows keep so far from a scarecrow (m).
const SCARECROW := 3.6
const GEESE_HIGH := 24.0
const SIZES: Array[float] = [0.42, 0.42, 0.4, 0.62, 1.15]
## Top of a tree over its place, before scaling (leafy, conifer).
const TOPS: Array[float] = [3.2, 4.6]

enum State { SIT, FLY, PECK, AWAY }

var rig: CameraRig
var birds: Array[Bird] = []
## Where people are seen, also those at work on a field (optional).
var citizens: CitizensView
## Knows where the scarecrows stand (optional).
var buildings: BuildingsView
## Hears them fly out (optional).
var ears: SoundView
var _sim: Simulation
var _flocks: Array[MultiMesh] = []
var _rng := RandomNumberGenerator.new()
## The tree each woodcutter's hut was busy with, so that its birds fly out once.
var _started: Dictionary[int, int] = {}
var _geese: Array[Bird] = []
var _next_geese := 25.0
var _next_check := 0.0
var _people: Dictionary[Vector2i, bool] = {}
## The player's own figure (INF = nobody walks).
var walker := Vector3.INF


class Bird:
	extends RefCounted
	var kind := BirdMeshes.Kind.SPARROW
	var state := State.SIT
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var goal := Vector3.ZERO
	## On the ground at the goal, or on a tree (its cell; -1 = none).
	var tree := -1
	var yaw := 0.0
	var folded := 1.0
	## Seconds until it does something else; for those bursting out of a tree: until it starts.
	var wait := 0.0
	var phase := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	_rng.seed = 7
	var feathers := ShaderMaterial.new()
	feathers.shader = SHADER
	for kind: int in BirdMeshes.Kind.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = BirdMeshes.bird(kind as BirdMeshes.Kind)
		mm.instance_count = MAX_ALL
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = feathers
		node.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(sim.region.size + 160, 90, sim.region.size + 160))
		add_child(node)
		_flocks.append(mm)
	# trees whose cutting goes on already (a loaded game)
	for b: Building in sim.buildings.buildings.values():
		if b.target >= 0 and b.work > 0:
			_started[b.id] = b.target
	sim.events.trees_removed.connect(func(cells: PackedInt32Array) -> void:
		for cell: int in cells:
			startle(Walk.centre(cell, sim.region.size), 4.5))


func _process(delta: float) -> void:
	if _sim == null:
		return
	step(minf(delta, 0.1), Vector2(rig.target.x, rig.target.z) if rig else Vector2.ONE * _sim.region.size * 0.5, rig.distance if rig else 40.0)


## One frame. around: what the camera looks at, from how far away.
func step(delta: float, around: Vector2, distance: float) -> void:
	_listen()
	if distance > CitizensView.MAX_DISTANCE:
		for mm: MultiMesh in _flocks:
			mm.visible_instance_count = 0
		return
	var night := PortLifeView.night_of(_sim)
	_next_check -= delta
	if _next_check <= 0.0:
		_next_check = 0.3
		_see_people()
		_keep(around, night)
	for i: int in range(birds.size() - 1, -1, -1):
		var b := birds[i]
		if Vector2(b.at.x, b.at.z).distance_to(around) > LOST or (b.state == State.AWAY and b.wait <= 0.0 and b.at.distance_to(b.goal) < 3.0):
			birds.remove_at(i)
			continue
		_live(b, delta, night)
	_pass_over(delta, around, night)
	_draw()


# --- flying out of a tree -----------------------------------------------------------------------------------------

## Woodcutters who have just begun a tree.
func _listen() -> void:
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.target < 0 or b.felled_tick >= 0 or _started.get(id, -1) == b.target:
			continue
		for c: Citizen in _sim.workforce.workers_of(id):
			if c.act == Citizen.Act.CHOP and c.walk == null and c.building_id == id and c.cell >= 0 \
					and Walk.centre(c.cell, _sim.region.size).distance_to(Walk.centre(b.target, _sim.region.size)) < 1.6:
				_started[id] = b.target
				burst(b.target, birds_in(b.target))
				break


## How many birds hide in a tree: mostly none, sometimes one or two, now and then a flock.
func birds_in(tree: int) -> int:
	if PortLifeView.night_of(_sim) > 0.7:
		return 0
	@warning_ignore("integer_division")
	var h := absi(hash(Vector2i(tree, _sim.tick / GameCalendar.MINUTES_PER_DAY)))
	var luck := h % 100
	if luck < FLOCK_CHANCE:
		return 6 + (h >> 8) % 6
	return 1 + (h >> 8) % 2 if luck < FLOCK_CHANCE + BIRD_CHANCE else 0


## Birds fly out of the crown one after another and away over the wood.
func burst(tree: int, count: int) -> void:
	var from := _top(tree)
	startle(Vector2(from.x, from.z), 3.0)
	if ears:
		ears.fly_out(from, count)
	var flock := count > 2
	var kind := (BirdMeshes.Kind.CROW if _rng.randf() < 0.3 else BirdMeshes.Kind.SPARROW) if flock else _song_bird()
	var way := _rng.randf() * TAU
	for i: int in count:
		if birds.size() >= MAX_ALL:
			return
		var b := Bird.new()
		b.kind = kind
		b.at = from + Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-1.2, -0.3), _rng.randf_range(-0.7, 0.7))
		b.phase = _rng.randf() * TAU
		b.wait = 0.05 + i * 0.07 + _rng.randf() * 0.15
		b.folded = 0.3
		birds.append(b)
		_flee(b, way + _rng.randf_range(-0.45, 0.45) if flock else _rng.randf() * TAU, flock)


func _flee(b: Bird, way: float, far: bool) -> void:
	b.state = State.AWAY if far else State.FLY
	b.tree = -1
	b.yaw = way
	var ahead := Vector3(sin(way), 0, cos(way))
	b.speed = ahead * _rng.randf_range(1.5, 3.0) + Vector3(0, _rng.randf_range(4.5, 7.0), 0)
	if far:
		b.goal = b.at + ahead * _rng.randf_range(60.0, 70.0) + Vector3(0, _rng.randf_range(12.0, 17.0), 0)
	else:
		_to_tree(b, Vector2(b.at.x, b.at.z) + Vector2(ahead.x, ahead.z) * 14.0, 10.0)


## Something loud: whoever sits near flies off.
func startle(at: Vector2, radius: float) -> void:
	for b: Bird in birds:
		if (b.state == State.SIT or b.state == State.PECK) and Vector2(b.at.x, b.at.z).distance_to(at) < radius:
			b.wait = _rng.randf() * 0.25
			_flee(b, atan2(b.at.x - at.x, b.at.z - at.y) + _rng.randf_range(-0.6, 0.6), false)


# --- everyday life ------------------------------------------------------------------------------------------------

func _song_bird() -> BirdMeshes.Kind:
	var luck := _rng.randf()
	if _sim.calendar.season(_sim.tick) == 3:
		return BirdMeshes.Kind.ROBIN if luck < 0.4 else BirdMeshes.Kind.TIT if luck < 0.7 else BirdMeshes.Kind.CROW
	return BirdMeshes.Kind.SPARROW if luck < 0.45 else BirdMeshes.Kind.TIT if luck < 0.7 else BirdMeshes.Kind.ROBIN if luck < 0.88 else BirdMeshes.Kind.CROW


## Keeps some birds around: new ones already sit in the trees or come flying from the edge.
func _keep(around: Vector2, night: float) -> void:
	var wanted := MAX_BIRDS if _sim.calendar.season(_sim.tick) != 3 else 10
	if birds.size() >= wanted or night > 0.8:
		return
	var b := Bird.new()
	b.kind = _song_bird()
	b.phase = _rng.randf() * TAU
	_to_tree(b, around, NEAR)
	if b.tree < 0:
		return
	if birds.size() < wanted * 0.6:
		b.at = b.goal
		b.state = State.SIT
		b.wait = _rng.randf_range(1.0, 14.0)
		b.yaw = _rng.randf() * TAU
	else:
		var way := _rng.randf() * TAU
		b.at = Vector3(around.x + sin(way) * 60.0, b.goal.y + 9.0, around.y + cos(way) * 60.0)
		b.folded = 0.0
	birds.append(b)


## Chooses a tree within the radius for the bird to fly to.
func _to_tree(b: Bird, around: Vector2, radius: float) -> void:
	var map := _sim.region
	for i: int in 24:
		var way := _rng.randf() * TAU
		var p := around + Vector2(sin(way), cos(way)) * radius * sqrt(_rng.randf())
		# the nearest tree of a small square
		for dz: int in range(-2, 3):
			for dx: int in range(-2, 3):
				var x := floori(p.x) + dx
				var z := floori(p.y) + dz
				if map.in_bounds(x, z) and map.has_tree(map.index(x, z)):
					b.tree = map.index(x, z)
					b.goal = _top(b.tree)
					b.state = State.FLY
					return
	b.tree = -1
	b.goal = Vector3(around.x, _solid(around) + 14.0, around.y)
	b.state = State.AWAY


## Chooses open ground nearby where nobody is.
func _to_ground(b: Bird, near: Vector2, radius: float) -> bool:
	var map := _sim.region
	for i: int in 12:
		var p := near + Vector2(_rng.randf_range(-radius, radius), _rng.randf_range(-radius, radius))
		var cell := Vector2i(floori(p.x), floori(p.y))
		if not map.in_bounds(cell.x, cell.y) or not _sim.paths.can_stand(cell.x, cell.y) or _scared(p):
			continue
		var i_cell := map.index(cell.x, cell.y)
		if _sim.paths.is_water(i_cell) or _sim.roads.has(i_cell):
			continue
		# open to the sky, so that nobody comes down through branches or a roof
		var open := true
		for d: Vector2 in [Vector2.ZERO, Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2), Vector2(1.4, 1.4), Vector2(-1.4, 1.4), Vector2(1.4, -1.4), Vector2(-1.4, -1.4)]:
			open = open and _solid(p + d) < map.surface_m(cell.x, cell.y) + 1.2
		if not open:
			continue
		b.tree = -1
		b.goal = Vector3(p.x, map.height_m(cell.x, cell.y) + 0.2 * SIZES[b.kind], p.y)
		b.state = State.FLY
		return true
	return false


func _live(b: Bird, delta: float, night: float) -> void:
	b.wait -= delta
	match b.state:
		State.SIT:
			b.folded = move_toward(b.folded, 1.0, delta * 4.0)
			if b.tree >= 0 and not _sim.region.has_tree(b.tree):
				_flee(b, _rng.randf() * TAU, false)
			elif b.wait <= 0.0:
				b.wait = _rng.randf_range(3.0, 12.0)
				if night < 0.4:
					if b.kind == BirdMeshes.Kind.CROW and _rng.randf() < 0.75 and _to_field(b, 30.0):
						pass  # after the seed, or what is left on the stubble
					elif _rng.randf() > 0.45 or not _flock_down(b):
						_to_tree(b, Vector2(b.at.x, b.at.z), 16.0)
				else:
					b.yaw += _rng.randf_range(-1.0, 1.0)
		State.PECK:
			b.folded = move_toward(b.folded, 1.0, delta * 5.0)
			if _scared(Vector2(b.at.x, b.at.z)):
				startle(Vector2(b.at.x, b.at.z), 2.5)  # one goes, all go
			elif b.wait <= 0.0 or night > 0.4:
				_to_tree(b, Vector2(b.at.x, b.at.z), 16.0)
			elif fposmod(b.phase + b.wait * 0.9, 2.3) < delta * 0.9:
				# a hop somewhere else
				b.yaw += _rng.randf_range(-1.2, 1.2)
				var to := Vector2(b.at.x + sin(b.yaw) * 0.3, b.at.z + cos(b.yaw) * 0.3)
				if _sim.paths.can_stand(floori(to.x), floori(to.y)) and absf(_solid(to) - (b.at.y - 0.2 * SIZES[b.kind])) < 0.01:
					b.at.x = to.x
					b.at.z = to.y
		_:
			if b.wait > 0.0 and b.folded > 0.2 and b.speed.y > 4.0:
				return  # still inside the crown
			_fly(b, delta)


## A field with seed on it or already mown, away from its scarecrow and the farmers.
func _to_field(b: Bird, radius: float) -> bool:
	var size := _sim.region.size
	for id: int in _sim.buildings.buildings:
		var f: Building = _sim.buildings.buildings[id]
		if not f.done or f.cells.is_empty():
			continue
		var p := ProductionSystem.progress(f, _sim.building_defs[f.def_id])
		if _sim.building_defs[f.def_id].sown() and p > Farming.SOWN + 0.05 and p < Farming.GATHER_FROM - 0.06:
			continue  # the grain stands too high
		if ProductionSystem.centre(f).distance_to(Vector2(b.at.x, b.at.z)) > radius:
			continue
		var field := buildings.field(id) if buildings else null
		var guard := field.scarecrow_cell() if field else -1
		for i: int in 8:
			var cell := f.cells[_rng.randi() % f.cells.size()]
			var at := Walk.centre(cell, size)
			if _scared(at) or (guard >= 0 and at.distance_to(Walk.centre(guard, size)) < SCARECROW):
				continue
			b.tree = -1
			b.goal = Vector3(at.x, _sim.region.surface_m(floori(at.x), floori(at.y)) + 0.14 + 0.2 * SIZES[b.kind], at.y)
			b.state = State.FLY
			return true
	return false


## The bird and one or two others who sit near come down together.
func _flock_down(b: Bird) -> bool:
	if not _to_ground(b, Vector2(b.at.x, b.at.z), 11.0):
		return false
	var near := Vector2(b.goal.x, b.goal.z)
	var n := 0
	for other: Bird in birds:
		if other != b and n < 3 and other.state == State.SIT and other.kind == b.kind and other.at.distance_to(b.at) < 18.0:
			n += 1 if _to_ground(other, near, 1.4) else 0
	return true


func _fly(b: Bird, delta: float) -> void:
	b.folded = move_toward(b.folded, 0.0, delta * 7.0)
	var way := b.goal - b.at
	var flat := Vector2(way.x, way.z).length()
	var target := b.goal
	if b.state == State.FLY:
		# in a bow over what is between
		target.y += minf(flat * 0.45, 4.5)
		var side := Vector2(b.speed.x, b.speed.z)
		var solid := 0.0
		for t: float in [0.0, 0.3, 0.6, 0.9]:
			solid = maxf(solid, _solid(Vector2(b.at.x, b.at.z) + side * t))
		if flat > 2.2:
			target.y = maxf(target.y, solid + 1.0)
			if b.at.y < solid + 0.3 and b.wait < -0.8:
				# first up, then on
				target = Vector3(b.at.x + way.x * 0.12, b.at.y + 4.0, b.at.z + way.z * 0.12)
	way = target - b.at
	var pace := (6.5 if b.kind != BirdMeshes.Kind.CROW else 5.5) if b.state == State.AWAY else clampf(flat * 1.6 + 0.9, 0.9, 6.0)
	b.speed = b.speed.lerp(way.normalized() * pace, 1.0 - exp(-delta * (1.6 if b.wait > -0.8 and b.speed.y > 2.0 else 3.5)))
	b.at += b.speed * delta
	b.at.y = maxf(b.at.y, _sim.region.surface_m(floori(b.at.x), floori(b.at.z)) + 0.07)
	var heading := Vector2(b.speed.x, b.speed.z)
	if heading.length() > 0.3:
		b.yaw = lerp_angle(b.yaw, atan2(heading.x, heading.y), 1.0 - exp(-delta * 7.0))
	if b.state == State.FLY and b.at.distance_to(b.goal) < 0.16:
		b.at = b.goal
		b.speed = Vector3.ZERO
		b.state = State.SIT if b.tree >= 0 else State.PECK
		b.wait = _rng.randf_range(5.0, 18.0)


func _see_people() -> void:
	_people.clear()
	var now := float(_sim.tick)
	for c: Citizen in _sim.population.citizens.values():
		if c.outside() and (c.cell >= 0 or c.walk):
			var p := c.walk.point(c.walk.progress(now), _sim.region.size) if c.walk else Walk.centre(c.cell, _sim.region.size)
			_add_person(p)
	if walker != Vector3.INF:
		_add_person(Vector2(walker.x, walker.z))
	if citizens:
		for at: Vector3 in citizens.places():
			_add_person(Vector2(at.x, at.z))


func _add_person(p: Vector2) -> void:
	_people[Vector2i(floori(p.x / SCARE), floori(p.y / SCARE))] = true


func _scared(at: Vector2) -> bool:
	var x := at.x / SCARE
	var z := at.y / SCARE
	for p: Vector2i in [Vector2i(floori(x), floori(z)), Vector2i(floori(x - 0.5), floori(z)), Vector2i(floori(x + 0.5), floori(z)),
			Vector2i(floori(x), floori(z - 0.5)), Vector2i(floori(x), floori(z + 0.5))]:
		if _people.has(p):
			return true
	return false


## Where a bird sits on a tree.
func _top(tree: int) -> Vector3:
	var at := FellingView.tree_at(_sim.region, tree)
	var i: int = _sim.region._tree_lookup().get(tree, 0)
	return at.origin + Vector3(0, TOPS[_sim.region.tree_kinds[i]] * at.basis.y.length() + 0.07, 0)


## Top of what stands at the place: ground, water, a roof or a tree (m).
func _solid(at: Vector2) -> float:
	var map := _sim.region
	var x := floori(at.x)
	var z := floori(at.y)
	if not map.in_bounds(x, z):
		return map.water_level_m()
	var cell := map.index(x, z)
	var h := map.surface_m(x, z)
	if map.has_tree(cell):
		return _top(cell).y
	var id := _sim.buildings.occupancy[cell]
	if _sim.walls.has(cell):
		return _sim.walls.towers.peak(cell, _sim.roads.height_m(x, z)) + 2.0
	if id:
		var b: Building = _sim.buildings.buildings.get(id)
		return h + (6.0 if b and b.cells.is_empty() else 0.8)
	return h


# --- wild geese ---------------------------------------------------------------------------------------------------

func _pass_over(delta: float, around: Vector2, night: float) -> void:
	var season := _sim.calendar.season(_sim.tick)
	if _geese.is_empty():
		if (season == 2 or season == 0) and night < 0.5:
			_next_geese -= delta
			if _next_geese <= 0.0:
				_next_geese = _rng.randf_range(45.0, 90.0) * (1.0 if season == 2 else 2.0)
				call_geese(around)
		return
	for i: int in _geese.size():
		var b := _geese[i]
		b.at += b.speed * delta
		b.at.y += sin(b.phase + Time.get_ticks_msec() / 900.0) * 0.12 * delta
	if Vector2(_geese[0].at.x, _geese[0].at.z).distance_to(around) > 110.0:
		_geese.clear()


## A wedge of geese: to the sea in autumn, back over the land in spring.
func call_geese(around: Vector2) -> void:
	var south := _sim.calendar.season(_sim.tick) != 0
	var yaw := (0.0 if south else PI) + _rng.randf_range(-0.35, 0.35)
	var ahead := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(ahead.z, 0, -ahead.x)
	var first := Vector3(around.x, _sim.region.water_level_m() + GEESE_HIGH, around.y) - ahead * 70.0 + side * _rng.randf_range(-12.0, 12.0)
	_geese.clear()
	for i: int in 9 + _rng.randi() % 5:
		var b := Bird.new()
		b.kind = BirdMeshes.Kind.GOOSE
		@warning_ignore("integer_division")
		var row := (i + 1) / 2
		b.at = first - ahead * row * 1.7 + side * row * 1.35 * (1.0 if i % 2 else -1.0) + Vector3(0, _rng.randf_range(-0.3, 0.3), 0)
		b.speed = ahead * 6.5
		b.yaw = yaw
		b.folded = 0.0
		b.phase = i * 0.7
		_geese.append(b)


# --- drawing ------------------------------------------------------------------------------------------------------

func _draw() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var counts: Array[int] = []
	counts.resize(_flocks.size())
	counts.fill(0)
	for list: Array[Bird] in [birds, _geese]:
		for b: Bird in list:
			if counts[b.kind] >= MAX_ALL:
				continue
			var basis := Basis(Vector3.UP, b.yaw)
			var wings := 0.0
			if b.state == State.PECK and b.speed == Vector3.ZERO and b.kind != BirdMeshes.Kind.GOOSE:
				# down to the seeds and up
				var peck := maxf(sin(now * 7.0 + b.phase * 5.0), 0.0) * (1.0 if sin(now * 0.9 + b.phase * 3.0) > -0.2 else 0.0)
				basis *= Basis(Vector3.RIGHT, 0.75 * peck)
			elif b.kind == BirdMeshes.Kind.GOOSE:
				wings = sin(now * 6.0 + b.phase) * 0.75
			elif b.state != State.SIT:
				basis *= Basis(Vector3.RIGHT, clampf(-b.speed.y * 0.09, -0.6, 0.4))
				wings = sin(now * (24.0 if b.kind != BirdMeshes.Kind.CROW else 13.0) + b.phase) * 0.95
			var n := counts[b.kind]
			_flocks[b.kind].set_instance_transform(n, Transform3D(basis.scaled(Vector3.ONE * SIZES[b.kind]), b.at))
			_flocks[b.kind].set_instance_custom_data(n, Color(wings, smoothstep(0.0, 1.0, b.folded), 0, 0))
			counts[b.kind] = n + 1
	for kind: int in _flocks.size():
		_flocks[kind].visible_instance_count = counts[kind]
