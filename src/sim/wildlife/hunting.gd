class_name Hunting
extends RefCounted
## Hunters: the people of a lodge go out together, follow a herd, sneak near it and shoot one animal with a bow. A deer or
## a boar takes two, who carry it home on a pole; alone one hunts hares and pheasants. Meat and hides count only when the
## game is at the lodge. Which animals may be taken: WildlifeSystem.may_hunt.

const HARVEST := &"game"
const MEAT := &"meat"
const HIDE := &"hide"
## By Animal.Kind.
const MEAT_OF: Array[int] = [14, 12, 4, 3]
const HIDE_OF: Array[int] = [2, 1, 0, 0]
## Where they begin to sneak and from where they shoot (m); farther than REACH they must follow it again.
const SNEAK_FROM := 24.0
const SHOOT_FROM := 10.0
const REACH := 15.0
const SNEAK_PACE := 0.5
const AIM_TICKS := 12
const SHOT_TICKS := 5
const TIE_TICKS := 16
const HIT_PERCENT := 75
const MOST_TRIES := 7
## A hunt begins only with so much of the day left; the search is repeated after so many ticks.
const LEAST_TIME := 200
const SEARCH_EVERY := 45
## With less of the day left they give up.
const LEAST_LEFT := 110
## Ticks at the lodge between two hunts.
const PAUSE := 40

var hunts: Dictionary[int, Hunt] = {}
## Animals brought home since the beginning.
var brought := 0
## No game was found from this lodge until that tick.
var _nothing: Dictionary[int, int] = {}
var _of: Dictionary[int, Hunt] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func hunts_here(def: BuildingDef) -> bool:
	return def != null and def.harvest == HARVEST


## The hunt somebody is out on (null = none).
func hunt_of(c: Citizen) -> Hunt:
	return _of.get(c.id)


## No more fits in the lodge until some is taken away.
func full(b: Building) -> bool:
	var def: BuildingDef = _sim.building_defs[b.def_id]
	return b.output.get(MEAT, 0) >= ProductionSystem.buffer_limit(def, def.recipe_outputs, MEAT)


func nothing_found(b: Building) -> bool:
	return _nothing.has(b.id)


## A hunter at the lodge with nothing to do: goes out with the others when everybody is here and there is game.
func set_out(c: Citizen, b: Building, left: int) -> bool:
	if hunts.has(b.id) or b.paused or full(b) or left < LEAST_TIME or _sim.tick < _nothing.get(b.id, 0):
		return false
	var party: Array[int] = []
	var door := _sim.routine.door_cell(b)
	for w: Citizen in _sim.workforce.workers_of(b.id):
		if w.walk != null or w.cell != door or _sim.logistics.hauls.has(w.id):
			return false  # wait for them
		party.append(w.id)
	if c.id not in party:
		return false
	var prey := _find(b, party.size() > 1)
	if prey == null:
		_nothing[b.id] = _sim.tick + SEARCH_EVERY
		return false
	_nothing.erase(b.id)
	var h := Hunt.new()
	h.lodge = b.id
	h.party = party
	h.prey = prey.id
	h.kind = prey.kind
	h.female = prey.female
	hunts[b.id] = h
	for id: int in party:
		_of[id] = h
	_begin(h, Hunt.Stage.TRACK)
	_approach(h)
	return true


## The nearest game one can walk to without crossing water.
func _find(b: Building, two: bool) -> Animal:
	var from := ProductionSystem.centre(b)
	var radius := (_sim.building_defs[b.def_id] as BuildingDef).work_radius
	var taken: Dictionary[int, bool] = {}
	for h: Hunt in hunts.values():
		taken[h.prey] = true
	var found: Array[Array] = []
	for id: int in _sim.wildlife.animals:
		var a := _sim.wildlife.animals[id]
		var d := a.at(_sim.tick).distance_to(from)
		if d > radius or taken.has(id) or (Hunt.big(a.kind) and not two) or not _sim.wildlife.may_hunt(a):
			continue
		# two people do not go out for a hare while there is a deer
		found.append([d + (60.0 if two and not Hunt.big(a.kind) else 0.0), id])
	found.sort()
	var door := _sim.routine.door_cell(b)
	var herds: Array[int] = []
	for f: Array in found:
		var a: Animal = _sim.wildlife.animals[f[1]]
		if a.herd in herds:
			continue
		herds.append(a.herd)
		if herds.size() > 3:
			break
		var cell := _cell_near(a.at(_sim.tick))
		if cell >= 0 and _sim.fleet.fishing.dry_way(door, cell):
			return a
	return null


## Animals within the radius: all of them, and those that may be hunted.
func game_near(from: Vector2, radius: int) -> Vector2i:
	var n := Vector2i.ZERO
	for a: Animal in _sim.wildlife.animals.values():
		if a.at(_sim.tick).distance_to(from) <= radius:
			n += Vector2i(1, 1 if _sim.wildlife.may_hunt(a) else 0)
	return n


func _cell_near(p: Vector2) -> int:
	return _sim.paths.nearest_free(clampi(floori(p.x), 0, _sim.region.size - 1), clampi(floori(p.y), 0, _sim.region.size - 1), 4)


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	for id: int in hunts.keys():
		_run(hunts[id])


func _run(h: Hunt) -> void:
	var b: Building = _sim.buildings.buildings.get(h.lodge)
	for id: int in h.party.duplicate():
		var c: Citizen = _sim.population.citizens.get(id)
		if b == null or c == null or c.workplace_id != h.lodge:
			h.party.erase(id)
			_of.erase(id)
			if c:
				_sim.routine.let_go(c)
	if h.party.is_empty():
		_end(h)
		return
	var prey: Animal = _sim.wildlife.animals.get(h.prey)
	if prey == null and h.stage < Hunt.Stage.CARRY:
		_give_up(h)
		return
	if h.stage not in [Hunt.Stage.AIM, Hunt.Stage.SHOT, Hunt.Stage.TIE] and not _all_there(h):
		# it may have come nearer or gone on meanwhile
		if h.stage == Hunt.Stage.TRACK and (_sim.tick - h.since) % 12 == 11:
			var d := _distance(h, prey)
			if d < SNEAK_FROM and not prey.moving():
				for id: int in h.party:
					_sim.routine.halt(_sim.population.citizens[id])
		return
	match h.stage:
		Hunt.Stage.TRACK, Hunt.Stage.STALK:
			var left := _sim.balance.work_end_minute - _sim.calendar.minute_of_day(_sim.tick)
			var d := _distance(h, prey)
			if d <= REACH and h.stage == Hunt.Stage.STALK:
				if prey.act != Animal.Act.FLEE:
					_begin(h, Hunt.Stage.AIM, AIM_TICKS)
					_pose(h, Citizen.Act.AIM)
				return
			h.tries += 1
			if h.tries > MOST_TRIES or left < LEAST_LEFT:
				_give_up(h)
			elif d < SNEAK_FROM + 4.0:
				_stalk(h)
			else:
				_approach(h)
		Hunt.Stage.AIM:
			if _sim.tick < h.until:
				return
			if _distance(h, prey) > REACH + 2.0 or prey.act == Animal.Act.FLEE:
				_begin(h, Hunt.Stage.STALK)
				_stalk(h)
				return
			_shoot(h, prey)
		Hunt.Stage.SHOT:
			if _sim.tick < h.until:
				return
			if h.hit:
				_begin(h, Hunt.Stage.FETCH)
				_send(h, prey.at(_sim.tick), Citizen.Act.TRACK, 1.0)
			else:
				_begin(h, Hunt.Stage.TRACK)
				_approach(h)
		Hunt.Stage.FETCH:
			_begin(h, Hunt.Stage.TIE, TIE_TICKS)
			_pose(h, Citizen.Act.DRESS)
		Hunt.Stage.TIE:
			if _sim.tick >= h.until:
				_sim.wildlife.remove(prey)
				_begin(h, Hunt.Stage.CARRY)
				_go_home(h, b, Citizen.Act.GAME)
		Hunt.Stage.CARRY:
			if not _at_door(h, b):
				_go_home(h, b, Citizen.Act.GAME)
				return
			b.output[MEAT] = b.output.get(MEAT, 0) + _sim.gifts.add(b, MEAT_OF[h.kind])
			if HIDE_OF[h.kind]:
				b.output[HIDE] = b.output.get(HIDE, 0) + _sim.gifts.add(b, HIDE_OF[h.kind])
			brought += 1
			if brought == 1:
				_sim.chronicle.add(&"first_game", [])
			_end(h)
		Hunt.Stage.HOME:
			_end(h)


func _shoot(h: Hunt, prey: Animal) -> void:
	h.hit = absi(hash(Vector3i(h.prey, _sim.tick, 71))) % 100 < HIT_PERCENT
	var at := prey.at(_sim.tick)
	var c: Citizen = _sim.population.citizens[h.party[0]]
	var from := Walk.centre(c.cell, _sim.region.size)
	var spot := at if h.hit else at + (at - from).normalized().rotated(0.35) * 3.0
	h.mark = Vector2i((spot * 100.0).round())
	if h.hit:
		_sim.wildlife.kill(prey)
	_sim.wildlife.frighten_herd(prey.herd, from)
	_begin(h, Hunt.Stage.SHOT, SHOT_TICKS)


func _begin(h: Hunt, stage: Hunt.Stage, ticks := 0) -> void:
	h.stage = stage
	h.since = _sim.tick
	h.until = _sim.tick + ticks


func _distance(h: Hunt, prey: Animal) -> float:
	var c: Citizen = _sim.population.citizens[h.party[0]]
	var here := c.walk.point(c.walk.progress(_sim.tick), _sim.region.size) if c.walk else Walk.centre(c.cell, _sim.region.size)
	return here.distance_to(prey.at(_sim.tick))


func _all_there(h: Hunt) -> bool:
	return h.party.all(func(id: int) -> bool: return _sim.population.citizens[id].walk == null)


func _at_door(h: Hunt, b: Building) -> bool:
	var door := _sim.routine.door_cell(b)
	return h.party.all(func(id: int) -> bool: return _sim.population.citizens[id].cell == door)


func _pose(h: Hunt, act: Citizen.Act) -> void:
	for id: int in h.party:
		_sim.population.citizens[id].act = act


## Walks to where one can begin to sneak.
func _approach(h: Hunt) -> void:
	h.stage = Hunt.Stage.TRACK
	h.since = _sim.tick
	_send_near(h, SNEAK_FROM - 3.0, Citizen.Act.TRACK, 1.0)


func _stalk(h: Hunt) -> void:
	h.stage = Hunt.Stage.STALK
	h.since = _sim.tick
	_send_near(h, SHOOT_FROM, Citizen.Act.STALK, SNEAK_PACE)


## To a place so far from the prey, on this side of it.
func _send_near(h: Hunt, distance: float, act: Citizen.Act, pace: float) -> void:
	var prey := _sim.wildlife.animals[h.prey]
	var c: Citizen = _sim.population.citizens[h.party[0]]
	var here := c.walk.point(c.walk.progress(_sim.tick), _sim.region.size) if c.walk else Walk.centre(c.cell, _sim.region.size)
	var at := prey.at(_sim.tick)
	var spot := at + (here - at).normalized() * minf(distance, here.distance_to(at))
	_send(h, spot, act, pace)


func _send(h: Hunt, spot: Vector2, act: Citizen.Act, pace: float) -> void:
	var cell := _cell_near(spot)
	for id: int in h.party:
		var c: Citizen = _sim.population.citizens[id]
		var goal := cell
		if goal < 0 or not _sim.fleet.fishing.dry_way(_sim.routine.cell_now(c), goal):
			goal = _sim.routine.cell_now(c)
		_sim.routine.send(c, act, goal, h.lodge, pace)


func _go_home(h: Hunt, b: Building, act: Citizen.Act) -> void:
	for id: int in h.party:
		_sim.routine.send(_sim.population.citizens[id], act, _sim.routine.door_cell(b), b.id, 0.85 if act == Citizen.Act.GAME else 1.0)


## Home with empty hands. An animal shot already is left to the forest.
func _give_up(h: Hunt) -> void:
	var prey: Animal = _sim.wildlife.animals.get(h.prey)
	if prey and prey.act == Animal.Act.DEAD:
		_sim.wildlife.remove(prey)
	_begin(h, Hunt.Stage.HOME)
	var b: Building = _sim.buildings.buildings.get(h.lodge)
	_go_home(h, b, Citizen.Act.TRACK)


func _end(h: Hunt) -> void:
	hunts.erase(h.lodge)
	var prey: Animal = _sim.wildlife.animals.get(h.prey)
	if prey and prey.act == Animal.Act.DEAD:
		_sim.wildlife.remove(prey)
	if _sim.buildings.buildings.has(h.lodge):
		_nothing.erase(h.lodge)
	for id: int in h.party:
		_of.erase(id)
		var c: Citizen = _sim.population.citizens.get(id)
		if c:
			_sim.routine.rest_at_work(c, h.lodge, PAUSE)


func to_dict() -> Dictionary:
	var list: Array = []
	for h: Hunt in hunts.values():
		list.append(h.to_list())
	var nothing: Array = []
	for id: int in _nothing:
		nothing.append([id, _nothing[id]])
	return {"brought": brought, "hunts": list, "nothing": nothing}


func from_dict(d: Dictionary) -> void:
	hunts.clear()
	_of.clear()
	_nothing.clear()
	brought = int(d.get("brought", 0))
	for l: Array in d.get("hunts", []):
		var h := Hunt.from_list(l)
		hunts[h.lodge] = h
		for id: int in h.party:
			_of[id] = h
	for l: Array in d.get("nothing", []):
		_nothing[int(l[0])] = int(l[1])
