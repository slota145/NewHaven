class_name TavernView
extends Node3D
## Life at the harbour taverns (TavernLife): the sailors on their way from the ships and on the terrace, mugs and plates on
## the tables, the light of the lanterns and the parrot. Also says where settlers of the evening are and what they do there:
## CitizensView asks for it. The inn of the settlement (InnWork) is shown here as well, with its skittles, draughts and the
## tower of mugs. The terrace is always seen; whoever sits inside only while one looks into the house.

const FAR := 170.0
const MOST := 60

var buildings: BuildingsView
var citizens: CitizensView
var ears: SoundView
var rig: CameraRig
## Beats of the music since it began, as it is heard (SoundView; -1 = silent).
var song := -1.0
## Whether the music of music_at() is that of the inn.
var at_inn := false
var _sim: Simulation
var fleet: FleetView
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
	## Over the skittle alley of an inn.
	var alley: OmniLight3D


func setup(sim: Simulation, clock: SimClock, wood: Material) -> void:
	_sim = sim
	_clock = clock
	_wood = wood
	_look = ShaderMaterial.new()
	_look.shader = CitizensView.SHADER
	for what: StringName in [&"table_mug", &"plate_fish", &"plate_cheese", &"bread_basket"]:
		var m := MeshBuilder.new()
		TavernWork.thing(m, what)
		WorkshopModels._mark(m, 0)  # nobody eats out in the snow
		_things[what] = _many(m.build(), _wood, false)
	var treat := MeshBuilder.new()
	TruffleWork.thing(treat, &"plate_truffles")
	_things[&"plate_truffles"] = _many(treat.build(), _wood, false)
	for what: StringName in [HullFitting.FITTINGS, &"new_ring", &"powder_barrel", HullMending.PLANKS]:
		_things[what] = _many(CitizenMeshes.load_of(what), _wood, false)
	for what: StringName in [&"tar_barrel", &"tar_barrel_open", &"tar_bucket"]:
		var m := MeshBuilder.new()
		TarWork.thing(m, what)
		_things[what] = _many(m.build(), _wood, false)
	for what: StringName in [&"stage", &"stage_rope", &"stage_plank"]:
		var m := MeshBuilder.new()
		HarbourWork.stage_thing(m, what)
		_things[what] = _many(m.build(), _wood, false)
	for what: StringName in DressingWork.THINGS:
		var m := MeshBuilder.new()
		DressingWork.thing(m, what)
		_things[what] = _many(m.build(), _wood, false)
	for what: StringName in [&"hot_mug", &"steam_puff"]:
		var m := MeshBuilder.new()
		SpiceWork.thing(m, what)
		WorkshopModels._mark(m, 0)
		_things[what] = _many(m.build(), _wood, false)
	_things[&"cook_basket"] = _many(PortMeshes.fish_basket(), _wood, false)
	for what: StringName in [&"pin", &"skittle_ball", &"piece_white", &"piece_black", &"juice_mug", &"plate_pie", &"pie_whole"]:
		var m := MeshBuilder.new()
		InnWork.thing(m, what)
		if what != &"pin" and what != &"skittle_ball":
			WorkshopModels._mark(m, 0)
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
			if _houses[id].parrot:
				_houses[id].parrot.queue_free()
			_houses[id].light.queue_free()
			if _houses[id].alley:
				_houses[id].alley.queue_free()
			_houses.erase(id)
	for id: int in _since.keys():
		if not tavern.evening.has(id):
			_since.erase(id)
	for g: TavernLife.Guest in tavern.sailors:
		_sailor(g, time, inside)
	for h: HarbourChores.Hand in _sim.chores.hands:
		_hand(h, time)
	_tarring(_sim.mending, time)
	_tarring(_sim.tarring, time)
	_tarring(_sim.fitting, time)
	_tarring(_sim.stowing, time)
	_tarring(_sim.dressing, time)
	for c: FishMarket.Cook in _sim.market.cooks:
		_cook(c, time)
	for id: int in tavern.evening:
		var c: Citizen = _sim.population.citizens.get(id)
		if tavern.is_here(c) and shows(c) and _sim.buildings.buildings.has(tavern.evening[id][0]):
			var how := look(c)
			if InnWork.sits(how[1]) or InnWork.lifts(how[1]) or tavern.evening[id][1] >= TavernLife.CHILDREN:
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
	var inn := _sim.tavern.is_inn(b)
	var middle := _world(b, Vector4(-1.0, 0, 2.5, 0)).origin
	var near := _near(middle)
	if h == null:
		h = House.new()
		if not inn:
			h.parrot = Parrot.new()
			add_child(h.parrot)
			var perch := _world(b, Vector4(TavernModels.PERCH.x - 0.08, TavernModels.FLOOR + TavernModels.PERCH_HIGH, TavernModels.PERCH.y, 0.35))
			h.parrot.setup(_wood, perch.origin, perch.basis.get_euler().y, b.id)
		h.light = OmniLight3D.new()
		h.light.light_color = Color("#ffbe62")
		h.light.omni_range = 9.0
		h.light.position = _world(b, Vector4(-1.05, 2.75, 3.4, 0) if not inn else Vector4(-1.4, 2.5, 3.5, 0)).origin
		add_child(h.light)
		if inn:
			h.alley = OmniLight3D.new()
			h.alley.light_color = Color("#ffbe62")
			h.alley.omni_range = 7.5
			h.alley.position = _world(b, Vector4(2.6, 2.4, -5.9, 0)).origin
			add_child(h.alley)
		_houses[b.id] = h
	var night := PortLifeView.night_of(_sim)
	var lit := TavernLife.hours(minute) and b.workers > 0 and near and night > 0.05
	h.light.visible = lit
	h.light.light_energy = 1.9 * night
	if inn:
		h.alley.visible = lit and not inside and (_settled(b, TavernLife.SKITTLES) or _settled(b, TavernLife.SKITTLES + 1))
		h.alley.light_energy = 1.6 * night
		if near and (not inside or _seen_inside(b.id)):
			_inn(b, inside, minute)
		return
	h.parrot.ears = ears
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


## What moves at the inn: pins and ball, the pieces on the board, a pie on the table and the child's tower.
func _inn(b: Building, inside: bool, minute: int) -> void:
	var tavern := _sim.tavern
	var there := func(at: Vector3, turn := Basis.IDENTITY) -> Transform3D: return BuildingModels.within(b, Transform3D(turn, at))
	var plays := not inside and (_settled(b, TavernLife.SKITTLES) or _settled(b, TavernLife.SKITTLES + 1))
	for at: Transform3D in InnWork.pins(_seconds, plays):
		_put(&"pin", there.call(at.origin, at.basis))
	var ball := InnWork.ball_at(_seconds if plays else 0.0)
	_put(&"skittle_ball", there.call(ball.origin, ball.basis))
	var level := InnModels.FLOOR if inside else BuildingModels.FLOOR_Y
	var board := InnModels.DRAUGHTS_IN if inside else InnModels.DRAUGHTS
	if TavernLife.hours(minute):
		for piece: Array in InnWork.pieces(_seconds if _settled(b, 4) and _settled(b, 5) else 0.0):
			_put(&"piece_white" if piece[0] else &"piece_black", there.call(Vector3(board.x, level + InnModels.BOARD_TOP, board.y) + (piece[1] as Vector3)))
	var table := InnModels.TABLE_IN if inside else InnModels.TABLE
	for place: int in TavernLife.INN_SEATS:
		if _settled(b, place):
			_put(&"pie_whole", there.call(Vector3(table.x, level + TavernModels.TABLE_TOP, table.y)))
			break
	if _settled(b, TavernLife.CHILDREN):
		var foot := InnWork.TOWER_IN if inside else InnWork.TOWER_AT
		for at: Transform3D in InnWork.tower(_seconds):
			_put(&"juice_mug", there.call(Vector3(foot.x, level, foot.y) + at.origin, at.basis))


## Whether somebody is at a place and no longer on the way to it.
func _settled(b: Building, place: int) -> bool:
	var who := _sim.tavern.at_place(b.id, place)
	if who is Citizen:
		var id: int = (who as Citizen).id
		var time := _sim.tick + (_clock.alpha() if _clock else 0.0)
		return _since.has(id) and time - _since[id] >= InnWork.steps(place, _sim.tavern.indoors())
	return who != null


func _put(what: StringName, at: Transform3D) -> void:
	var n: int = _counts.get(what, 0)
	if n < MOST:
		_things[what].set_instance_transform(n, at)
		_counts[what] = n + 1


## The mug or the plate before somebody, unless they hold it up.
func _serve(b: Building, place: int, good: StringName, pose: float, inside: bool) -> void:
	var inn := _sim.tavern.is_inn(b)
	if good == &"" or not inn and place >= TavernLife.SEATS:
		return
	var at := InnWork.setting(place, inside) if inn else TavernWork.setting(place, inside)
	if at == Vector3.INF:
		return
	var there := _world(b, Vector4(at.x, at.y, at.z, 0.3 * place))
	if inn and good == TavernLife.JUICE:
		if place < TavernLife.CHILDREN:
			_put(&"plate_pie", there)
		elif not InnWork.lifts(pose):
			_put(&"juice_mug", there)
		return
	if TavernLife.drink(good):
		if TavernWork.lifts(pose):
			return
		if good != TavernLife.MULLED:
			_put(&"table_mug", there)
			return
		_put(&"hot_mug", there)
		for i: int in 3:
			# it steams
			var t := fposmod(_seconds * 0.45 + i / 3.0 + place * 0.21, 1.0)
			var size := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.6, 1.0, t)) * (0.8 + 0.8 * t)
			_put(&"steam_puff", Transform3D(Basis(Vector3.UP, t * 2.0 + i).scaled(Vector3.ONE * maxf(size, 0.01)), there.origin + Vector3(0.03 * sin(t * 7.0 + i), 0.17 + 0.34 * t, 0.02 * cos(t * 5.0 + i))))
	else:
		_put(&"plate_truffles" if good == TavernLife.TREAT else &"plate_cheese" if good == &"cheese" else &"plate_fish", there)


## What somebody at a place has got.
func _good_of(who: RefCounted) -> StringName:
	if who is TavernLife.Guest:
		var g: TavernLife.Guest = who
		return g.good if _sim.tick >= g.since else &""
	return _sim.tavern.treated.get((who as Citizen).id, &"") if who else &""


func _pose(b: Building, place: int, good: StringName) -> float:
	var opposite := _good_of(_sim.tavern.at_place(b.id, place ^ 1)) if place < TavernLife.SEATS else &""
	if _sim.tavern.is_inn(b):
		return InnWork.guest_pose(place, good, opposite != &"", _sim.tavern.indoors(), _seconds, song * 0.5 if song >= 0.0 else _seconds / 1.07)
	var h: House = _houses.get(b.id)
	var robbed := h != null and h.parrot != null and h.parrot.fuss > 0.0 and h.parrot.victim == place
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
			var way := _way(b, g.seat, inside)
			var p := TavernWork.along(way, share)
			if p.y < 0.1 and not _seen_inside(b.id):
				return
			at = Vector4(p.x, _height(b, p), p.y, p.z + (PI if g.phase == TavernLife.Phase.GOING else 0.0))
			pose = 1.0 + fposmod(share * TavernWork.length(way) / CitizensView.STEP_LENGTH, 1.0) * 0.998
		else:
			if inside and not _seen_inside(b.id):
				return
			at = _seat(b, g.seat, inside)
			pose = _pose(b, g.seat, _good_of(g))
			up = -CitizensView.SITTING
			_serve(b, g.seat, _good_of(g), pose, inside)
		var there := _world(b, at)
		there.origin.y += up
		_person(g.ship, g.number, there, pose, _good_of(g))
	elif g.walk:
		_person(g.ship, g.number, _on_the_way(g.walk, g.number, time), _step(g.walk, time), _good_of(g))


## Somebody between the ship and a house or a frame on the quay.
func _on_the_way(walk: Walk, number: int, time: float) -> Transform3D:
	var way := walk.progress(time)
	var size := _sim.region.size
	var p := walk.point(way, size)
	var next := walk.point(minf(way + 0.6, walk.cells.size() - 1.0), size) - walk.point(maxf(way - 0.4, 0.0), size)
	var yaw := atan2(next.x, next.y)
	# two of a ship go side by side
	p += Vector2(cos(yaw), -sin(yaw)) * (0.28 - 0.3 * (number % 3))
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _ground(p), p.y))


static func _step(walk: Walk, time: float) -> float:
	return 1.0 + fposmod(walk.progress(time) / CitizensView.STEP_LENGTH, 1.0) * 0.998


## A sailor who mends the sail on the quay.
func _hand(h: HarbourChores.Hand, time: float) -> void:
	var stool := HarbourWork.seat(_sim, h.spot, h.seat)
	stool.origin.y -= CitizensView.SITTING
	var before := HarbourWork.frame(_sim, h.spot) * Vector3(-1.0 if h.seat == 0 else 1.0, 0, 1.5)
	var number := h.number + 4  # not the faces of those in the tavern
	if h.phase == HarbourChores.Phase.SITTING:
		var share := (time - h.since) / HarbourWork.STEP
		if share >= 1.0:
			_person(h.ship, number, stool, HarbourWork.mending(_seconds, h.seat))
		else:
			_person(h.ship, number, Transform3D(stool.basis, before.lerp(Vector3(stool.origin.x, before.y, stool.origin.z), clampf(share, 0.0, 1.0))), 1.0 + fposmod(share * 0.6, 1.0) * 0.99)
	elif h.walk:
		_person(h.ship, number, _on_the_way(h.walk, h.number, time), _step(h.walk, time))


## Two sailors who tar the hull of their ship: with barrels on the way, then along the quay with brushes (HullTarring).
## Those who fetch powder for the guns hand it down the hatch (PowderStowing). Those who nail fittings on do the same with boxes and hammers (HullFitting).
func _tarring(job: HullTarring, time: float) -> void:
	var iron := job is HullFitting
	var powder := job is PowderStowing
	var mends := job is HullMending
	var dresses := job is HullDressing
	var what := &"paint_crate" if dresses else HullMending.PLANKS if mends else HullFitting.FITTINGS if iron else &"powder_barrel" if powder else &"tar_barrel"
	var boat: Boat = _sim.fleet.boats.get(job.ship)
	if boat == null or not boat.has_place:
		return
	var foot := _sim.tavern.gangway(job.ship)
	if foot < 0:
		return
	var need := job.needs(boat)
	var done := job.painted(boat.id, time)
	for i: int in need if dresses and job.since else ceili(need * (1.0 - done)) if job.since else mini(job.on_board(boat), need):
		_put(&"tar_barrel_open" if job.since and i == 0 and what == &"tar_barrel" else what, HarbourWork.tar_barrel(_sim, boat, i) * Transform3D(Basis.IDENTITY, Vector3(0, 0.17 if iron or dresses else 0.0, 0)))
	if mends and job.since:
		_mending(boat, time)
		return
	var slot: StringName = _sim.dressing.at_work(boat.id, time)[0] if dresses else &""
	if dresses and job.since:
		done = _sim.dressing.at_work(boat.id, time)[1]
		if slot != &"paint":
			_dressing(boat, slot)
			return
	for h: HullTarring.Hand in job.hands:
		var number := h.number + 6  # other faces than those at the sails
		if h.walk:
			var at := _on_the_way(h.walk, h.number, time)
			var loaded := h.phase == HullTarring.Phase.BRING
			_person(job.ship, number, at, _step(h.walk, time) + (14.0 if loaded else 0.0))
			if loaded and _near(at.origin):
				_put(what, at * Transform3D(Basis.IDENTITY, CitizensView.LOAD + (Vector3.ZERO if iron or dresses else Vector3(0, -0.2, 0.02))))
		elif job.since:
			var how := HarbourWork.tarring(_sim, boat, h.number, done, job.paint_ticks(boat), _seconds)
			var works := (how[1] as float) >= HarbourWork.MOP
			if iron and works:
				how[1] = HarbourWork.NAILING + fposmod(_seconds / 0.9 + h.number * 0.41, 1.0) * 0.998
			if powder:
				_person(job.ship, number, how[0], 64.0 + fposmod(_seconds / 1.3 + h.number * 0.5, 1.0) * 0.99)
				continue
			_person(job.ship, number, how[0], how[1], &"", (&"mallet" if iron else &"brush") if works else &"")
			_put(&"new_ring" if iron else &"paint_pot" if dresses else &"tar_bucket", how[2])
		else:
			_person(job.ship, number, HarbourWork.tar_place(_sim, boat, h.number, 0.0), 0.0)


## Something new is put up on a ship: at the bow or the stern on a stage, or by the ropes of the mast (DressingWork).
func _dressing(boat: Boat, slot: StringName) -> void:
	var node := fleet.ship_node(boat.id) if fleet else null
	if node == null or slot == &"":
		return
	var hull := node.hull.transform
	var how := DressingWork.at_ship(node.look, slot)
	var hauls := slot in [&"sails", &"pennant"]
	for i: int in 2:
		if i < how[0].size():
			var at: Transform3D = hull * (how[0][i] as Transform3D)
			if hauls:
				_person(boat.id, 6 + i, at, 9.0 + fposmod(_seconds * 0.8 + i * 0.5, 1.0) * 0.998)
			else:
				_person(boat.id, 6 + i, at, HarbourWork.NAILING + fposmod(_seconds / (1.3 if i == 0 else 0.9) + i * 0.41, 1.0) * 0.998, &"", &"brush" if i == 0 else &"mallet")
		else:
			# the other one looks up from the quay whether it is straight
			var ahead := hull.basis.z.dot(Vector3(absf(boat.out.y), 0, absf(boat.out.x))) > 0.0
			var along := absf((how[0][0] as Transform3D).origin.z)
			var at := HarbourWork.tar_place(_sim, boat, int(ahead == ((how[0][0] as Transform3D).origin.z > 0.0)), maxf(along - 1.6, 0.0))
			var to := (hull * (how[0][0] as Transform3D)).origin - at.origin
			_person(boat.id, 6 + i, Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), at.origin), 218.0 + fposmod(_seconds / 4.0, 1.0) * 0.998)
	for stage: Transform3D in how[1]:
		_put(&"stage", hull * stage)
		for k: int in 2:
			_put(&"stage_rope", hull * DressingWork.rope(stage * Vector3(1.12 if k == 0 else -1.12, 0, 0.12), how[2][_nearer(stage * Vector3(1.12 if k == 0 else -1.12, 0, 0), how[2])]))


static func _nearer(to: Vector3, places: Array) -> int:
	return 0 if to.distance_to(places[0]) < to.distance_to(places[1]) else 1


## Two sailors on a stage that hangs from the rail, before the hole they are nailing planks over; or on the quay, where the
## side they are at looks at it. Afterwards they pull the top of the mast up from the deck.
func _mending(boat: Boat, time: float) -> void:
	var node := fleet.ship_node(boat.id) if fleet else null
	if node == null:
		return
	var hull := node.hull.transform
	var next := HullMending.next_hole(boat)
	if next.is_empty():
		for i: int in 2:
			var at := HarbourWork.haul_place(node.look, i)
			_person(boat.id, 6 + i, hull * at, 9.0 + fposmod(_seconds * 0.8 + i * 0.5, 1.0) * 0.998)
		return
	var side: int = next[0]
	var hole: Vector3 = next[1]
	var share := _sim.mending.at_hole(boat, time).y
	var ground := HarbourWork.quay_beside(_sim, boat, hull, side, hole.x)
	var stage := HarbourWork.stage_at(node.look, side, hole)
	for i: int in 2:
		var at := hull * stage * Transform3D(Basis.IDENTITY, Vector3(0.62 if i else -0.62, 0, 0))
		if ground != INF:
			at.origin.y = ground
			at.basis = Basis(Vector3.UP, atan2(at.basis.z.x, at.basis.z.z))
		_person(boat.id, 6 + i, at, HarbourWork.NAILING + fposmod(_seconds / 0.9 + i * 0.41, 1.0) * 0.998, &"", &"mallet")
	if ground == INF:
		_put(&"stage", hull * stage)
		var up := HarbourWork.rail(node.look, hole.x) - stage.origin.y
		for x: float in [-1.12, 1.12]:
			_put(&"stage_rope", hull * stage * Transform3D(Basis.from_scale(Vector3(1, up, 1)), Vector3(x, 0, 0.12)))
	for i: int in 3:
		if share > 0.15 + 0.27 * i:
			_put(&"stage_plank", hull * HarbourWork.plank_at(node.look, side, hole, i))


## The cook of a ship, at the fish market and on the way (MarketWork).
func _cook(c: FishMarket.Cook, time: float) -> void:
	const NUMBER := 9
	if c.walk:
		var at := _on_the_way(c.walk, NUMBER, time)
		_person(c.ship, NUMBER, at, _step(c.walk, time) if c.fish == 0 else 15.0 + fposmod(c.walk.progress(time) / CitizensView.STEP_LENGTH, 1.0) * 0.998)
		if c.fish and _near(at.origin):
			_put(&"cook_basket", at * Transform3D(Basis.IDENTITY, CitizensView.LOAD))
	elif c.phase == FishMarket.Phase.CHOOSING and _sim.buildings.buildings.has(c.market):
		var how := MarketWork.visit(FishMarket.COOK_PLACE, time - c.since, c.since + FishMarket.CHOOSING - time)
		var spot := MarketView.stand(_sim.buildings.buildings[c.market], how[0])
		_person(c.ship, NUMBER, Transform3D(Basis(Vector3.UP, spot.w), Vector3(spot.x, spot.y, spot.z)), how[1] if how[1] >= 0.0 else MarketWork.buyer_pose(FishMarket.COOK_PLACE, _seconds))


func _seat(b: Building, place: int, inside: bool) -> Vector4:
	return InnWork.seat(place, inside) if _sim.tavern.is_inn(b) else TavernWork.seat(place, inside)


func _way(b: Building, place: int, inside: bool) -> PackedVector2Array:
	return InnWork.way(place, inside) if _sim.tavern.is_inn(b) else TavernWork.way(place, inside)


func _height(b: Building, p: Vector3) -> float:
	return InnWork.height(Vector2(p.x, p.y), _below(b)) if _sim.tavern.is_inn(b) else TavernWork.height(p.y, _below(b))


func _ground(p: Vector2) -> float:
	return citizens._ground(p) if citizens else _sim.region.height_m(floori(p.x), floori(p.y))


func _person(ship: int, number: int, at: Transform3D, pose: float, good := &"", tool := &"") -> void:
	if not _near(at.origin):
		return
	var style: GuestStyle = null
	if ship > 0 and _sim.fleet.boats.has(ship):
		style = GuestStyle.of(_sim.fleet.boats[ship].kind)
	var kind := style.kind if style else PersonMeshes.SAILOR
	if not _people.has(kind):
		_people[kind] = _many(PersonMeshes.whole(kind, style != null and style.female, true), _look, true)
	var salt := absi(hash(Vector2i(ship, number * 7 + 3)))
	# shirt, trousers and skin, hair, pose
	var data := Color(salt % 8, (salt >> 3) % 6 + 16 * ((salt >> 6) % 4), (salt >> 9) % 5, pose)
	_figure(kind, at, data)
	if tool != &"" and not _people.has(tool):
		_people[tool] = _many(PersonMeshes.tool(tool), _look, true)
	if tool != &"":
		_figure(tool, at, data)
	if TavernWork.lifts(pose) and TavernLife.drink(good):
		var mug := &"mug_red" if good == TavernLife.MULLED else &"mug"
		if not _people.has(mug):
			_people[mug] = _many(PersonMeshes.tool(mug), _look, true)
		_figure(mug, at, data)
	if ears:
		ears.hear(-1000 - ship * 10 - number, pose, at.origin)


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
	var inn := _sim.tavern.is_inn(b)
	var share := (time - _since[c.id]) / (InnWork.steps(place, inside) if inn else float(TavernLife.STEPS))
	var at := _seat(b, place, inside)
	var pose := 0.0
	if share < 1.0 and share >= 0.0:
		var way := _way(b, place, inside)
		var p := TavernWork.along(way, share)
		at = Vector4(p.x, _height(b, p), p.y, p.z)
		pose = 1.0 + fposmod(share * TavernWork.length(way) / CitizensView.STEP_LENGTH, 1.0) * 0.998
	else:
		var good := _good_of(c)
		pose = _pose(b, place, good)
		if inn and not inside and (place == TavernLife.SKITTLES or place == TavernLife.SKITTLES + 1):
			var how := InnWork.bowler(place, _settled(b, TavernLife.SKITTLES * 2 + 1 - place), _seconds)
			at = how[0]
			pose = how[1]
		if place == TavernLife.DANCE or place == TavernLife.DANCE + 1:
			# round and round, and the other way after a while
			var turn := _seconds * 0.9 * (1.0 if fposmod(_seconds, 34.0) < 17.0 else -1.0)
			var middle := TavernWork.DANCE_AT if not inside else Vector2(-1.1, -3.05)
			if inn:
				middle = InnWork.DANCE_IN if inside else InnWork.DANCE_AT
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


## Where somebody plays now, the nearest place (Vector3.INF = nowhere); at_inn says of which house.
func music_at(from := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	for b: Building in _sim.tavern.houses():
		if _sim.tavern.music(b.id):
			var at := _terrace(b)
			if best == Vector3.INF or from != Vector3.INF and at.distance_squared_to(from) < best.distance_squared_to(from):
				best = at
				at_inn = _sim.tavern.is_inn(b)
	return best
