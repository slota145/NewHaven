class_name TavernView
extends Node3D
## Life at the harbour taverns (TavernLife): the sailors on their way from the ships and on the terrace, mugs and plates on
## the tables, the light of the lanterns and the parrot. Also says where settlers of the evening are and what they do there:
## CitizensView asks for it. The terrace is always seen; whoever sits inside only while one looks into the house.

const FAR := 170.0
const MOST := 40

var buildings: BuildingsView
var citizens: CitizensView
var ears: SoundView
var rig: CameraRig
## Beats of the music since it began, as it is heard (SoundView; -1 = silent).
var song := -1.0
var _sim: Simulation
var _clock: SimClock
var _wood: Material
var _people: Dictionary[StringName, MultiMesh] = {}
var _counts: Dictionary[StringName, int] = {}
var _look: ShaderMaterial
var _things: Dictionary[StringName, MultiMesh] = {}
var _houses: Dictionary[int, House] = {}
var _since: Dictionary[int, float] = {}
var _seconds := 0.0


class House:
	extends RefCounted
	var parrot: Parrot
	var light: OmniLight3D


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood
	_look = ShaderMaterial.new()
	_look.shader = CitizensView.SHADER
	for what: StringName in [&"table_mug", &"plate_fish", &"plate_cheese", &"bread_basket"]:
		var m := MeshBuilder.new()
		TavernWork.thing(m, what)
		_things[what] = _many(m.build(), _wood, false)


func _many(mesh: Mesh, material: Material, people: bool) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = people
	multi.mesh = mesh
	multi.instance_count = MOST
	multi.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.custom_aabb = AABB(Vector3(-100, -5, -100), Vector3(_sim.region.size + 200, 80, _sim.region.size + 300))
	add_child(node)
	return multi


func _process(delta: float) -> void:
	if _sim == null:
		return
	if _clock == null or not _clock.paused:
		_seconds += delta
	update(delta if _clock == null or not _clock.paused else 0.0)


func update(delta: float) -> void:
	_counts.clear()
	var tavern := _sim.tavern
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	var inside := tavern.indoors()
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var houses := tavern.houses()
	var there: Dictionary[int, bool] = {}
	for b: Building in houses:
		there[b.id] = true
		_house(b, delta, inside, minute)
	for id: int in _houses.keys():
		if not there.has(id):
			_houses[id].parrot.queue_free()
			_houses[id].light.queue_free()
			_houses.erase(id)
	for id: int in _since.keys():
		if not tavern.evening.has(id):
			_since.erase(id)
	for g: TavernLife.Guest in tavern.sailors:
		_sailor(g, time, inside)
	for id: int in tavern.evening:
		var c: Citizen = _sim.population.citizens.get(id)
		if tavern.is_here(c) and shows(c) and _sim.buildings.buildings.has(tavern.evening[id][0]):
			var how := look(c)
			if TavernWork.sits(how[1]):
				_serve(_sim.buildings.buildings[tavern.evening[id][0]], tavern.evening[id][1], _good_of(c), how[1], inside)
	for what: StringName in _things:
		_things[what].visible_instance_count = _counts.get(what, 0)
	for what: StringName in _people:
		_people[what].visible_instance_count = _counts.get(what, 0)


func _near(at: Vector3) -> bool:
	return rig == null or Vector2(at.x - rig.target.x, at.z - rig.target.z).length() < FAR


func _seen_inside(id: int) -> bool:
	return buildings != null and buildings.is_open(id)


## Height of the street before the steps over the floor of the plot.
func _below(b: Building) -> float:
	var cell := _sim.routine.door_cell(b)
	return _sim.region.height_m(cell % _sim.region.size, floori(float(cell) / _sim.region.size)) - b.base_height * RegionMap.HEIGHT_STEP


func _world(b: Building, at: Vector4) -> Transform3D:
	return BuildingModels.within(b, Transform3D(Basis(Vector3.UP, at.w), Vector3(at.x, at.y, at.z)))


# --- the house ----------------------------------------------------------------------------------------------

func _house(b: Building, delta: float, inside: bool, minute: int) -> void:
	var h: House = _houses.get(b.id)
	var middle := _world(b, Vector4(-1.0, 0, 2.5, 0)).origin
	var near := _near(middle)
	if h == null:
		h = House.new()
		h.parrot = Parrot.new()
		add_child(h.parrot)
		var perch := _world(b, Vector4(TavernModels.PERCH.x - 0.08, TavernModels.FLOOR + TavernModels.PERCH_HIGH, TavernModels.PERCH.y, 0.35))
		h.parrot.setup(_wood, perch.origin, perch.basis.get_euler().y, b.id)
		h.light = OmniLight3D.new()
		h.light.light_color = Color("#ffbe62")
		h.light.omni_range = 9.0
		h.light.position = _world(b, Vector4(-1.05, 2.75, 3.4, 0)).origin
		add_child(h.light)
		_houses[b.id] = h
	h.parrot.ears = ears
	var night := PortLifeView.night_of(_sim)
	var lit := TavernLife.hours(minute) and b.workers > 0 and near and night > 0.05
	h.light.visible = lit
	h.light.light_energy = 1.9 * night
	h.parrot.visible = near and (not inside or _seen_inside(b.id))
	if not near:
		return
	if inside:
		# on the bar, out of the wet
		h.parrot.home = _world(b, Vector4(-2.1, TavernModels.FLOOR + 1.0, -4.0, 0.0)).origin
	else:
		h.parrot.home = _world(b, Vector4(TavernModels.PERCH.x - 0.08, TavernModels.FLOOR + TavernModels.PERCH_HIGH, TavernModels.PERCH.y, 0)).origin
	var bread: Dictionary[int, Vector3] = {}
	var tables := {}
	for place: int in TavernLife.SEATS:
		var who := _sim.tavern.at_place(b.id, place)
		if who == null:
			continue
		@warning_ignore("integer_division")
		var table: int = place / 4
		if not tables.has(table):
			tables[table] = true
			if not inside or _seen_inside(b.id):
				var t := TavernModels.TABLES_IN[table] if inside else TavernModels.TABLES[table]
				_put(&"bread_basket", _world(b, Vector4(t.x, TavernModels.FLOOR + TavernModels.TABLE_TOP, t.y, 0.4)))
		if not inside:
			bread[place] = _world(b, Vector4(TavernModels.TABLES[table].x, TavernModels.FLOOR + TavernModels.TABLE_TOP + 0.02, TavernModels.TABLES[table].y - 0.2, 0)).origin
	h.parrot.live(delta, bread, minute >= TavernLife.CLOSE or minute < 6 * 60)


func _put(what: StringName, at: Transform3D) -> void:
	var n: int = _counts.get(what, 0)
	if n < MOST:
		_things[what].set_instance_transform(n, at)
		_counts[what] = n + 1


## The mug or the plate before somebody, unless they hold it up.
func _serve(b: Building, place: int, good: StringName, pose: float, inside: bool) -> void:
	if place >= TavernLife.SEATS or good == &"":
		return
	var at := TavernWork.setting(place, inside)
	var there := _world(b, Vector4(at.x, at.y, at.z, 0.3 * place))
	if good in TavernLife.DRINKS:
		if not TavernWork.lifts(pose):
			_put(&"table_mug", there)
	else:
		_put(&"plate_cheese" if good == &"cheese" else &"plate_fish", there)


## What somebody at a place has got.
func _good_of(who: RefCounted) -> StringName:
	if who is TavernLife.Guest:
		var g: TavernLife.Guest = who
		return g.good if _sim.tick >= g.since else &""
	return _sim.tavern.treated.get((who as Citizen).id, &"") if who else &""


func _pose(b: Building, place: int, good: StringName) -> float:
	var opposite := _good_of(_sim.tavern.at_place(b.id, place ^ 1)) if place < TavernLife.SEATS else &""
	var h: House = _houses.get(b.id)
	var robbed := h != null and h.parrot.fuss > 0.0 and h.parrot.victim == place
	return TavernWork.guest_pose(place, good, opposite != &"", robbed, _seconds, song * 0.5 if song >= 0.0 else _seconds / 1.07)


# --- sailors ------------------------------------------------------------------------------------------------

func _sailor(g: TavernLife.Guest, time: float, inside: bool) -> void:
	var b: Building = _sim.buildings.buildings.get(g.building)
	var at := Vector4.ZERO
	var pose := 0.0
	var up := 0.0
	var steps := float(TavernLife.STEPS)
	if b and (g.phase == TavernLife.Phase.SITTING or g.phase == TavernLife.Phase.GOING and g.walk and time < g.walk.depart_tick):
		var share := clampf((time - g.since) / steps + 1.0, 0.0, 1.0) if g.phase == TavernLife.Phase.SITTING else clampf((g.walk.depart_tick - time) / steps, 0.0, 1.0)
		if share < 1.0:
			var way := TavernWork.way(g.seat, inside)
			var p := TavernWork.along(way, share)
			if p.y < 0.1 and not _seen_inside(b.id):
				return
			at = Vector4(p.x, TavernWork.height(p.y, _below(b)), p.y, p.z + (PI if g.phase == TavernLife.Phase.GOING else 0.0))
			pose = 1.0 + fposmod(share * TavernWork.length(way) / CitizensView.STEP_LENGTH, 1.0) * 0.998
		else:
			if inside and not _seen_inside(b.id):
				return
			at = TavernWork.seat(g.seat, inside)
			pose = _pose(b, g.seat, _good_of(g))
			up = -CitizensView.SITTING
			_serve(b, g.seat, _good_of(g), pose, inside)
		var there := _world(b, at)
		there.origin.y += up
		_person(g, there, pose)
	elif g.walk:
		var way := g.walk.progress(time)
		var size := _sim.region.size
		var p := g.walk.point(way, size)
		var next := g.walk.point(minf(way + 0.6, g.walk.cells.size() - 1.0), size) - g.walk.point(maxf(way - 0.4, 0.0), size)
		var yaw := atan2(next.x, next.y)
		# two of a ship go side by side
		var beside := Vector2(cos(yaw), -sin(yaw)) * (0.28 - 0.3 * (g.number % 3))
		p += beside
		pose = 1.0 + fposmod(way / CitizensView.STEP_LENGTH, 1.0) * 0.998
		_person(g, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _ground(p), p.y)), pose)


func _ground(p: Vector2) -> float:
	return citizens._ground(p) if citizens else _sim.region.height_m(floori(p.x), floori(p.y))


func _person(g: TavernLife.Guest, at: Transform3D, pose: float) -> void:
	if not _near(at.origin):
		return
	var style: GuestStyle = null
	if g.ship > 0 and _sim.fleet.boats.has(g.ship):
		style = GuestStyle.of(_sim.fleet.boats[g.ship].kind)
	var kind := style.kind if style else PersonMeshes.SAILOR
	if not _people.has(kind):
		_people[kind] = _many(PersonMeshes.whole(kind, style != null and style.female, true), _look, true)
	var salt := absi(hash(Vector2i(g.ship, g.number * 7 + 3)))
	# shirt, trousers and skin, hair, pose
	var data := Color(salt % 8, (salt >> 3) % 6 + 16 * ((salt >> 6) % 4), (salt >> 9) % 5, pose)
	_figure(kind, at, data)
	if TavernWork.lifts(pose) and _good_of(g) in TavernLife.DRINKS:
		if not _people.has(&"mug"):
			_people[&"mug"] = _many(PersonMeshes.tool(&"mug"), _look, true)
		_figure(&"mug", at, data)
	if ears:
		ears.hear(-1000 - g.ship * 10 - g.number, pose, at.origin)


func _figure(kind: StringName, at: Transform3D, data: Color) -> void:
	var n: int = _counts.get(kind, 0)
	if n < MOST:
		_people[kind].set_instance_transform(n, at)
		_people[kind].set_instance_custom_data(n, data)
		_counts[kind] = n + 1


# --- settlers -----------------------------------------------------------------------------------------------

## Whether a settler of the evening is to be seen.
func shows(c: Citizen) -> bool:
	return not _sim.tavern.indoors() or _seen_inside(_sim.tavern.evening[c.id][0])


## Where a settler of the evening is (direction in w), and the pose.
func look(c: Citizen) -> Array:
	var house: int = _sim.tavern.evening[c.id][0]
	var place: int = _sim.tavern.evening[c.id][1]
	var b: Building = _sim.buildings.buildings[house]
	var inside := _sim.tavern.indoors()
	var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
	if not _since.has(c.id):
		_since[c.id] = time
	var share := (time - _since[c.id]) / TavernLife.STEPS
	var at := TavernWork.seat(place, inside)
	var pose := 0.0
	if share < 1.0 and share >= 0.0:
		var way := TavernWork.way(place, inside)
		var p := TavernWork.along(way, share)
		at = Vector4(p.x, TavernWork.height(p.y, _below(b)), p.y, p.z)
		pose = 1.0 + fposmod(share * TavernWork.length(way) / CitizensView.STEP_LENGTH, 1.0) * 0.998
	else:
		var good := _good_of(c)
		pose = _pose(b, place, good)
		if place > TavernLife.STOOL:
			# round and round, and the other way after a while
			var turn := _seconds * 0.9 * (1.0 if fposmod(_seconds, 34.0) < 17.0 else -1.0)
			var middle := TavernWork.DANCE_AT if not inside else Vector2(-1.1, -3.05)
			var out := Vector2(at.x - middle.x, at.z - middle.y).rotated(-turn)
			at = Vector4(middle.x + out.x, at.y + 0.05 * absf(sin(fposmod(pose, 1.0) * TAU)), middle.y + out.y, atan2(-out.x, -out.y))
	var there := _world(b, at)
	return [Vector4(there.origin.x, there.origin.y, there.origin.z, there.basis.get_euler().y), pose]


# --- for the sounds -----------------------------------------------------------------------------------------

func _terrace(b: Building) -> Vector3:
	return _world(b, Vector4(-1.0, 1.4, 2.6, 0)).origin


## Taverns where people talk, by number.
func murmur() -> Dictionary[int, Vector3]:
	var out: Dictionary[int, Vector3] = {}
	for b: Building in _sim.tavern.houses():
		if _sim.tavern.company(b.id) >= 2:
			out[b.id] = _terrace(b)
	return out


## Where somebody plays now (Vector3.INF = nowhere).
func music_at() -> Vector3:
	for b: Building in _sim.tavern.houses():
		if _sim.tavern.music(b.id):
			return _terrace(b)
	return Vector3.INF
