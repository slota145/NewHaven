class_name HensView
extends Node3D
## The hens of the coops as one sees them: who lives there says the simulation (Flock), where they walk only this view knows.
## They come out in the morning, wander about not far from the coop, peck, scratch and bathe in the dust, flutter out of the
## way of people, come running when grain is scattered and go up the ramp in the evening. Chicks follow a hen in a line.
## They keep out of gardens, fields, water and buildings. Drawn near the camera only.

const REACH := 70.0
const MAX_DISTANCE := 95.0
## How far from the coop they go (m), and in winter.
const ROAM := 9.0
const ROAM_WINTER := 3.8
const WALK := 0.75
const RUN := 2.6
const RAMP := 0.7
const STRIDE := 0.42
const CHICK_STRIDE := 0.16
## People nearer than this scare them.
const SCARE := 1.35
## When they go to sleep (minute of the day), each a little later than the other, and when they come out.
const TO_BED := 18 * 60 + 40
const RISE := 6 * 60 + 5
const MODELS: Array[AnimalMeshes.Model] = [AnimalMeshes.Model.HEN_WHITE, AnimalMeshes.Model.HEN_RUST, AnimalMeshes.Model.HEN_SPECKLED,
	AnimalMeshes.Model.ROOSTER, AnimalMeshes.Model.CHICK]
const ROOSTER := 3
const CHICK := 4

enum Does { STAND, PECK, SCRATCH, BATHE, CROW, LAY, SLEEP }

var rig: CameraRig
var citizens: CitizensView
var buildings: BuildingsView
var ears: SoundView
var shown := 0
var _sim: Simulation
var _clock: SimClock
var _meshes: Array[MultiMesh] = []
var _counts := PackedInt32Array()
var _birds: Dictionary[Vector2i, Bird] = {}
var _rng := RandomNumberGenerator.new()
var _people: Array[Vector3] = []
var _seconds := 0.0
## Coops that had no hens when last looked at: the first ones come out of a crate in the yard.
var _empty: Dictionary[int, bool] = {}


class Bird:
	extends RefCounted
	var at := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var phase := 0.0
	var head := 0.0
	var lie := 0.0
	var hop := 0.0
	## Where it goes, point by point; a point on the ramp or in a nest has its height in heights (else -INF = the ground).
	var way: Array[Vector2] = []
	var heights: Array[float] = []
	var speed := WALK
	var does := Does.STAND
	var wait := 0.0
	## What it does when it has arrived.
	var then := Does.STAND
	var inside := false
	var home := false
	var check := 0.0
	var seen := 0


func setup(sim: Simulation, clock: SimClock) -> void:
	_sim = sim
	_clock = clock
	_rng.seed = 29
	for model: AnimalMeshes.Model in MODELS:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = AnimalMeshes.mesh(model)
		mm.instance_count = 64
		mm.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = AnimalMeshes.material(model)
		node.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(sim.region.size + 10, 90, sim.region.size + 10))
		node.visible = false
		add_child(node)
		_meshes.append(mm)
	_counts.resize(_meshes.size())


func _process(delta: float) -> void:
	if _sim == null:
		return
	var time := _sim.tick + _clock.alpha() if _clock else float(_sim.tick)
	var pace: float = (0.0 if _clock.paused else _clock.speed()) if _clock else 1.0
	step(minf(delta, 0.1), time, pace, Vector2(rig.target.x, rig.target.z) if rig else Vector2.ONE * _sim.region.size * 0.5, rig.distance if rig else 40.0)


## One frame, as WildlifeView.step.
func step(delta: float, time: float, pace: float, around: Vector2, distance: float) -> void:
	_counts.fill(0)
	shown = 0
	var passed := delta * pace
	_seconds += passed
	if distance < MAX_DISTANCE:
		if citizens:
			_people = citizens.places()
		for id: int in _sim.buildings.buildings:
			var b: Building = _sim.buildings.buildings[id]
			if b.flock and b.done and b.middle().distance_to(around) < REACH:
				_coop(b, b.flock, time, passed)
	if Engine.get_process_frames() % 60 == 0:
		for key: Vector2i in _birds.keys():
			if Engine.get_process_frames() - _birds[key].seen > 60:
				_birds.erase(key)
	for i: int in _meshes.size():
		_meshes[i].visible_instance_count = _counts[i]
		(get_child(i) as MultiMeshInstance3D).visible = _counts[i] > 0


## Where the birds of a coop are that can be seen.
func places(building_id: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for key: Vector2i in _birds:
		if key.x == building_id and not _birds[key].inside:
			out.append(Vector3(_birds[key].at.x, _birds[key].y, _birds[key].at.y))
	return out


func _coop(b: Building, f: Flock, time: float, passed: float) -> void:
	if f.hens.is_empty():
		_empty[b.id] = true
		return
	var minute := fposmod(time, GameCalendar.MINUTES_PER_DAY)
	var day := floori(time / GameCalendar.MINUTES_PER_DAY)
	var open := buildings != null and buildings.is_open(b.id)
	var leader: Bird = null
	var broody := f.brood > 0
	var crowd: Array[Bird] = []
	for i: int in f.hens.size():
		var h := f.hens[i]
		var chick := not f.grown(h, _sim.tick)
		var key := Vector2i(b.id, h.id)
		var bird: Bird = _birds.get(key)
		var bed: bool = minute >= TO_BED + i * 3 + (12 if h.rooster else 0) or minute < RISE + i * 4 - (4 if h.rooster else 0) \
				or _sim.weather.level > 0.22 + 0.02 * mini(i, 10)  # nobody likes wet feathers
		var sits := broody and not chick and not h.rooster
		if sits:
			broody = false
		if bird == null:
			bird = _new_bird(b, bed, h)
			_birds[key] = bird
		bird.seen = Engine.get_process_frames()
		if passed > 0.0:
			if sits:
				_brood(b, bird, passed)
			elif bed:
				_to_bed(b, bird, passed)
			elif chick and leader and not leader.inside:
				_after(b, bird, leader, passed)
			else:
				_live(b, f, bird, h, passed, day)
			_move(b, bird, passed, chick)
		if not chick and not h.rooster and not sits and (leader == null or leader.inside):
			leader = bird
		if chick:
			leader = bird if leader and not leader.inside else leader
		crowd.append(bird)
		_draw(b, f, h, bird, i, chick, open)
	_empty.erase(b.id)
	if passed > 0.0:
		_apart(b, crowd, passed)


## Birds that stand do not stand in each other.
func _apart(b: Building, crowd: Array[Bird], passed: float) -> void:
	for i: int in crowd.size():
		var bird := crowd[i]
		if bird.inside or not bird.way.is_empty() or bird.does == Does.LAY or bird.home:
			continue
		for other: Bird in crowd:
			var d := bird.at - other.at
			if other == bird or other.inside or d.length_squared() > 0.2 or absf(other.y - bird.y) > 0.3:
				continue
			var way := d.normalized() if d.length_squared() > 0.0001 else Vector2.from_angle(i * 2.4)
			var next := bird.at + way * minf(0.5 * passed, 0.05)
			if _open(b, next) and _in_plot(b, next) == _in_plot(b, bird.at):
				bird.at = next


func _new_bird(b: Building, bed: bool, h: Flock.Hen) -> Bird:
	var bird := Bird.new()
	bird.yaw = _rng.randf() * TAU
	bird.inside = bed
	bird.wait = _rng.randf_range(0.5, 4.0)
	bird.at = _spot(b, _yard_point())
	if _empty.has(b.id):
		# out of the crate, right at the keeper's feet
		bird.at = _spot(b, Vector2(-0.6, 2.3) + Vector2.from_angle(h.id * 1.3) * 0.35)
		bird.hop = 0.3
		bird.wait = 0.0
	elif not bed:
		for i: int in 6:
			var goal := _outside(b)
			if goal != Vector2.INF:
				bird.at = goal
				break
	bird.y = _height(b, bird.at)
	return bird


# --- what they do -------------------------------------------------------------------------------------------

func _live(b: Building, f: Flock, bird: Bird, h: Flock.Hen, passed: float, day: int) -> void:
	if bird.inside:
		# down the ramp
		_come_out(b, bird)
		bird.then = Does.CROW if h.rooster else Does.STAND
		_add(bird, _spot(b, _yard_point()))
	bird.home = false
	if bird.does == Does.LAY:
		bird.wait -= passed
		if bird.wait <= 0.0:
			# down from the nest with a flutter
			bird.does = Does.STAND
			bird.hop = 0.5
			_go(bird, WALK)
			_leave_nests(b, bird)
		return
	var called := f.chore == Flock.Chore.FEED and _sim.tick >= f.chore_from + 2
	if (called or f.fed_until > 0 and _sim.tick < f.fed_until - 13 * 60 + 25) and not (_in_plot(b, bird.at) and not _in_yard(b, bird.at)):
		if bird.way.is_empty() and _in_yard(b, bird.at) and bird.then == Does.PECK:
			bird.does = Does.PECK
			bird.wait = maxf(bird.wait, 0.5)
			return
		if not bird.way.is_empty() and bird.then == Does.PECK and _in_yard(b, bird.way[-1]):
			return
		if _go_to(b, bird, _spot(b, Vector2(_rng.randf_range(-2.75, -1.6), _rng.randf_range(1.6, 2.8))), RUN if called else WALK, Does.PECK):
			return
	bird.check -= passed
	if bird.check <= 0.0:
		bird.check = 0.15
		if f.chore != Flock.Chore.FEED and _scared(b, bird):
			return
	if not bird.way.is_empty():
		return
	bird.wait -= passed
	if bird.wait > 0.0:
		return
	bird.wait = _rng.randf_range(2.0, 7.0)
	var dice := _rng.randf()
	if not h.rooster and dice < 0.05 and _to_nest(b, bird):
		return
	if dice < 0.42:
		bird.does = Does.PECK
	elif dice < 0.56:
		bird.does = Does.SCRATCH if not h.rooster or day % 2 else Does.CROW
	elif dice < 0.61 and _sim.calendar.season(_sim.tick) != 3:
		bird.does = Does.BATHE
		bird.wait += 6.0
	else:
		var goal := _spot(b, _yard_point()) if _rng.randf() < 0.3 else _outside(b)
		if goal != Vector2.INF:
			_go_to(b, bird, goal, WALK * _rng.randf_range(0.8, 1.2), [Does.PECK, Does.PECK, Does.SCRATCH, Does.STAND][_rng.randi() % 4])
	if bird.does == Does.CROW and bird.way.is_empty():
		_call(&"rooster", bird)
	elif _rng.randf() < 0.12:
		_call(&"hens", bird)


func _come_out(b: Building, bird: Bird) -> void:
	bird.inside = false
	bird.at = _spot(b, Vector2(CoopModels.DOOR_X, CoopModels.HOUSE.end.y))
	bird.y = _deck(b)
	_go(bird, RAMP)
	_add(bird, _spot(b, Vector2(CoopModels.DOOR_X, CoopModels.RAMP_Z)))


func _call(what: StringName, bird: Bird) -> void:
	if ears and SoundBook.SOUNDS.has(what):
		ears.play(what, Vector3(bird.at.x, bird.y + 0.4, bird.at.y))


## Away from whoever comes too near, with beating wings.
func _scared(b: Building, bird: Bird) -> bool:
	for p: Vector3 in _people:
		var d := bird.at - Vector2(p.x, p.z)
		if d.length_squared() > SCARE * SCARE or absf(p.y - bird.y) > 1.5:
			continue
		if d.length_squared() < 0.001:
			d = Vector2.from_angle(_rng.randf() * TAU)
		if bird.speed >= RUN and not bird.way.is_empty() and d.dot(bird.way[0] - bird.at) > 0.0:
			return true
		for turn: float in [0.0, 0.7, -0.7, 1.5, -1.5]:
			var goal := bird.at + d.normalized().rotated(turn) * _rng.randf_range(1.8, 2.8)
			# not further and further from home
			if goal.distance_to(b.middle()) > maxf(ROAM, bird.at.distance_to(b.middle())):
				continue
			if _clear(b, bird.at, goal):
				_go(bird, RUN, Does.STAND)
				_add(bird, goal)
				bird.hop = 0.55
				bird.wait = 1.0
				if _rng.randf() < 0.4:
					_call(&"hens", bird)
				return true
		return false
	return false


## Behind the hen, or the chick before it.
func _after(b: Building, bird: Bird, leader: Bird, passed: float) -> void:
	bird.home = false
	if bird.inside:
		_come_out(b, bird)
	if bird.way.size() and bird.speed == RAMP:
		return
	bird.does = Does.PECK if leader.way.is_empty() else Does.STAND
	bird.way.clear()
	bird.heights.clear()
	var gap := leader.at - bird.at
	var far := gap.length()
	if far > 0.32:
		var pace := clampf((far - 0.28) * 3.0, 0.3, 3.2)
		var step_ := minf(pace * passed, far - 0.3)
		var next := bird.at + gap / far * step_
		if far > 12.0:
			next = leader.at
		bird.at = next
		bird.phase += step_
		bird.yaw = lerp_angle(bird.yaw, atan2(gap.x, gap.y), minf(passed * 8.0, 1.0))
		bird.does = Does.STAND
		bird.check = 0.1  # still walks in this moment
	else:
		bird.check -= passed


func _to_bed(b: Building, bird: Bird, _passed: float) -> void:
	if bird.inside or bird.home and not bird.way.is_empty():
		return
	if bird.home:
		bird.inside = true
		return
	if bird.does == Does.LAY:
		bird.does = Does.STAND
		_go(bird, WALK)
		_leave_nests(b, bird)
	if not bird.way.is_empty() and _in_plot(b, bird.at) and not _in_yard(b, bird.at):
		return  # first out of the aisle
	bird.home = true
	if not _go_to(b, bird, _spot(b, Vector2(CoopModels.DOOR_X, CoopModels.RAMP_Z + 0.25)), WALK * 1.35, Does.SLEEP):
		bird.inside = true  # nobody sees how it got there
		return
	_add(bird, _spot(b, Vector2(CoopModels.DOOR_X, CoopModels.HOUSE.end.y - 0.05)), _deck(b))


## On the middle nest until the chicks are there.
func _brood(b: Building, bird: Bird, _passed: float) -> void:
	var nest := CoopModels.NESTS[0]
	bird.inside = false
	bird.way.clear()
	bird.heights.clear()
	bird.does = Does.LAY
	bird.wait = 1.0
	bird.at = _spot(b, Vector2(nest.x, nest.z))
	bird.y = _level(b, nest.y)
	bird.yaw = _front(b)


func _to_nest(b: Building, bird: Bird) -> bool:
	var nest := CoopModels.NESTS[1 + _rng.randi() % 2]
	var place := _spot(b, Vector2(nest.x, nest.z))
	for other: Bird in _birds.values():
		if other != bird and (other.at.distance_squared_to(place) < 0.2 or other.then == Does.LAY and not other.way.is_empty() and other.way[-1].distance_squared_to(place) < 0.2):
			return false
	if not _go_to(b, bird, _spot(b, Vector2(-0.2, 1.2)), WALK, Does.LAY):
		return false
	_add(bird, _spot(b, Vector2(0.05, -0.55)))
	_add(bird, _spot(b, Vector2(nest.x, -0.75)))
	_add(bird, place, _level(b, nest.y))
	return true


func _leave_nests(b: Building, bird: Bird) -> void:
	var x := _local(b, bird.at).x
	_add(bird, _spot(b, Vector2(x, -0.75)))
	_add(bird, _spot(b, Vector2(0.05, -0.55)))
	_add(bird, _spot(b, Vector2(-0.2, 1.2)))


# --- ways ---------------------------------------------------------------------------------------------------

func _go(bird: Bird, speed: float, then := Does.STAND) -> void:
	bird.way.clear()
	bird.heights.clear()
	bird.speed = speed
	bird.then = then
	bird.does = Does.STAND


func _add(bird: Bird, p: Vector2, y := -INF) -> void:
	bird.way.append(p)
	bird.heights.append(y)


## A way over open ground; the yard of the coop has one entrance, at its front. False = none was found.
func _go_to(b: Building, bird: Bird, goal: Vector2, speed: float, then: Does) -> bool:
	var points: Array[Vector2] = []
	var gate := _spot(b, Vector2(-1.5, 3.45))
	var from := bird.at
	var out := _in_yard(b, goal)
	if _in_yard(b, from) != out:
		points.append(gate)
	points.append(goal)
	var a := from
	for i: int in points.size():
		if not _clear(b, a, points[i]):
			if i > 0 or not out:
				return false
			# around the corner to the gate
			var cells := _sim.paths.route(_cell(from), _cell(gate))
			if cells.is_empty() or cells.size() > 60:
				return false
			var round_: Array[Vector2] = []
			for k: int in range(1, cells.size(), 2):
				round_.append(Walk.centre(cells[k], _sim.region.size))
			round_.append_array(points)
			points = round_
			break
		a = points[i]
	_go(bird, speed, then)
	for p: Vector2 in points:
		_add(bird, p)
	return true


func _cell(p: Vector2) -> int:
	return _sim.region.index(floori(p.x), floori(p.y))


## A place on open ground not far from the coop (INF = none found).
func _outside(b: Building) -> Vector2:
	var far := ROAM_WINTER if _sim.calendar.season(_sim.tick) == 3 else ROAM
	var gate := _spot(b, Vector2(-1.5, 3.45))
	for i: int in 5:
		var p := b.middle() + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(3.5, far)
		if not _in_yard(b, p) and _open(b, p) and _clear(b, gate, p):
			return p
	return Vector2.INF


func _open(b: Building, p: Vector2) -> bool:
	var x := floori(p.x)
	var z := floori(p.y)
	if _in_yard(b, p):
		return true
	if not _sim.paths.can_stand(x, z) or _sim.region.has_tree(_sim.region.index(x, z)):
		return false
	return not _sim.buildings.decks.has(_sim.region.index(x, z))


## Whether a hen can walk straight from one place to the other: no walls, fences, water, trees or high steps.
func _clear(b: Building, from: Vector2, to: Vector2) -> bool:
	var n := ceili(from.distance_to(to) / 0.3)
	var last := _ground(b, from)
	var inside := _in_plot(b, from)
	for i: int in range(1, n + 1):
		var p := from.lerp(to, float(i) / n)
		if not _open(b, p):
			return false
		var y := _ground(b, p)
		# up to the yard and down again they flutter
		if absf(y - last) > (0.6 if inside == _in_plot(b, p) else 1.6):
			return false
		inside = _in_plot(b, p)
		last = y
	return true


# --- places -------------------------------------------------------------------------------------------------

## A place of the model in the world.
static func _spot(b: Building, p: Vector2) -> Vector2:
	var at := BuildingModels.place(b) * BuildingModels.at(b, Vector3(p.x, 0, p.y))
	return Vector2(at.x, at.z)


static func _local(b: Building, p: Vector2) -> Vector2:
	var at := BuildingModels.at(b, BuildingModels.place(b).affine_inverse() * Vector3(p.x, 0, p.y))
	return Vector2(at.x, at.z)


static func _in_yard(b: Building, p: Vector2) -> bool:
	return Rect2(-3.02, -0.05, 3.0, 3.07).has_point(_local(b, p))


static func _level(b: Building, y: float) -> float:
	return b.base_height * RegionMap.HEIGHT_STEP + y


static func _deck(b: Building) -> float:
	return _level(b, CoopModels.DECK)


static func _front(b: Building) -> float:
	return b.rotation * PI * 0.5


## Somewhere in the yard beside the ramp, the bowl and the trough.
func _yard_point() -> Vector2:
	return Vector2(_rng.randf_range(-2.7, -1.75), _rng.randf_range(0.3, 1.5)) if _rng.randf() < 0.4 else Vector2(_rng.randf_range(-1.95, -0.3), _rng.randf_range(1.8, 2.75))


func _ground(b: Building, p: Vector2) -> float:
	if _in_plot(b, p):
		return _level(b, BuildingModels.FLOOR_Y)
	return citizens.ground_at(p) if citizens else _sim.region.surface_m(floori(p.x), floori(p.y))


static func _in_plot(b: Building, p: Vector2) -> bool:
	var at := _local(b, p)
	return absf(at.x) < 3.0 and absf(at.y) < 3.0 and not (at.x > 0.0 and at.y > 0.0)


## The ground there, or the ramp.
func _height(b: Building, p: Vector2) -> float:
	var at := _local(b, p)
	if absf(at.x - CoopModels.DOOR_X) < 0.3 and at.y > CoopModels.HOUSE.end.y - 0.1 and at.y < CoopModels.RAMP_Z:
		var k := (CoopModels.RAMP_Z - at.y) / (CoopModels.RAMP_Z - CoopModels.HOUSE.end.y)
		return _level(b, lerpf(BuildingModels.FLOOR_Y, CoopModels.DECK, minf(k, 1.0)) + 0.04)
	return _ground(b, p)


# --- every frame --------------------------------------------------------------------------------------------

func _move(b: Building, bird: Bird, passed: float, chick: bool) -> void:
	bird.hop = maxf(bird.hop - passed, 0.0)
	var to := _height(b, bird.at)
	if bird.does == Does.LAY:
		to = bird.y
	if not bird.way.is_empty():
		var gap := bird.way[0] - bird.at
		var step_ := bird.speed * passed
		if bird.heights[0] > -INF and bird.way.size() == 1 and bird.then == Does.LAY:
			bird.hop = maxf(bird.hop, 0.1)  # up into the nest
			to = bird.heights[0]
		if gap.length() <= step_ + 0.02:
			bird.at = bird.way.pop_front()
			var high: float = bird.heights.pop_front()
			if bird.way.is_empty():
				bird.does = bird.then
				if bird.then == Does.LAY:
					bird.wait = _rng.randf_range(14.0, 26.0)
					bird.y = high
					to = high
				elif bird.then == Does.CROW:
					bird.wait = 2.5
					_call(&"rooster", bird)
				else:
					bird.wait = maxf(bird.wait, _rng.randf_range(1.5, 5.0))
		else:
			bird.at += gap.normalized() * step_
			bird.yaw = lerp_angle(bird.yaw, atan2(gap.x, gap.y), minf(passed * 7.0, 1.0))
		bird.phase += step_
	elif bird.does == Does.LAY:
		bird.yaw = lerp_angle(bird.yaw, _front(b), minf(passed * 5.0, 1.0))
	if absf(bird.y - to) > 0.35 and not bird.way.is_empty() and bird.speed != RAMP:
		bird.hop = maxf(bird.hop, 0.25)
	bird.y = lerpf(bird.y, to, minf(passed * (6.0 if chick else 9.0), 1.0)) if absf(bird.y - to) < 3.0 else to
	var down := 0.0
	var beat := fmod(_seconds + bird.phase, 2.6)
	if bird.way.is_empty():
		match bird.does:
			Does.PECK:
				down = 1.0 if fmod(beat, 0.65) < 0.4 and beat < 1.95 else 0.45
			Does.SCRATCH:
				down = 0.6 if beat < 1.5 else 1.0
			Does.CROW:
				down = -0.28 if bird.wait > 0.6 else 0.0
	bird.head = move_toward(bird.head, down, passed * 7.0)
	bird.lie = move_toward(bird.lie, 1.0 if bird.does in [Does.BATHE, Does.LAY, Does.SLEEP] and bird.way.is_empty() else 0.0, passed * 3.0)


func _draw(b: Building, f: Flock, h: Flock.Hen, bird: Bird, i: int, chick: bool, open: bool) -> void:
	var size := 1.0
	var model := ROOSTER if h.rooster else h.look
	if chick:
		# yellow for the first half, then a small hen
		var age := clampf(float(_sim.tick - h.hatched) / Poultry.GROW_TICKS, 0.0, 1.0)
		if age < 0.5:
			model = CHICK
			size = lerpf(1.0, 1.6, age * 2.0)
		else:
			size = lerpf(0.5, 0.95, age * 2.0 - 1.0)
	elif h.rooster:
		size = 1.12
	if bird.inside:
		if open:
			var at := CoopModels.perch(i)
			var place := BuildingModels.within(b, Transform3D(Basis(Vector3.UP, 0.25 * (i % 3 - 1)), at))
			_put(model, place.scaled_local(Vector3.ONE * size), Color(0.0, 0.35, 1.0, 0.0))
		return
	var gait := 0.0
	var walks := not bird.way.is_empty() or chick and bird.check > 0.0 and bird.does == Does.STAND
	if bird.hop > 0.0:
		gait = 5.0 + fmod(_seconds * 5.0 + i * 0.3, 1.0) * 0.999
	elif walks:
		gait = 1.0 + fposmod(bird.phase / ((CHICK_STRIDE if model == CHICK else STRIDE) * size) + i * 0.21, 1.0) * 0.999
	elif bird.does == Does.SCRATCH and fmod(_seconds + bird.phase, 2.6) < 1.5:
		gait = 1.0 + fmod(_seconds * 2.6, 1.0) * 0.999
	var up := sin(clampf(bird.hop / 0.55, 0.0, 1.0) * PI) * 0.28
	if bird.does == Does.LAY and bird.way.is_empty():
		up -= 0.03
	var basis_ := Basis(Vector3.UP, bird.yaw)
	if bird.does == Does.BATHE and bird.lie > 0.9:
		basis_ = basis_ * Basis(Vector3.BACK, 0.16 * sin(_seconds * 9.0) * maxf(sin(_seconds * 1.1 + i), 0.0))
	_put(model, Transform3D(basis_.scaled(Vector3.ONE * size), Vector3(bird.at.x, bird.y + up, bird.at.y)), Color(gait, bird.head, bird.lie, 0.0))


func _put(model: int, at: Transform3D, data: Color) -> void:
	var n := _counts[model]
	if n >= _meshes[model].instance_count:
		return
	_meshes[model].set_instance_transform(n, at)
	_meshes[model].set_instance_custom_data(n, data)
	_counts[model] = n + 1
	shown += 1
