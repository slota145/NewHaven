class_name GuardPlaces
extends RefCounted
## Places where the player wants somebody to stand guard: on a wall, on a tower, at a gate, on a quay or in the middle of the
## settlement. Nobody is assigned to them: whoever is on duty takes them in turns, and there are always some left for soup and
## straw dummies. One place costs nothing and holds nobody fast; where the wall is gone it waits for a new one.

enum Hours { ALWAYS, DAY, NIGHT }

const HOURS: Array[String] = ["dzień i noc", "w dzień", "w nocy"]
const TURNS := 8
## Metres between two of them, to an engine, and from the keep.
const APART := 1.3
const FREE := 1.4
const FAR := 160.0
const MOST := 40
## The part of those on duty who may stand at such places at the same time.
const PART := 0.6
## Ticks before the end of a watch at which the next one may set out, besides their way up: whoever comes early is saluted.
const OVERLAP := 30
## A bear keeps this far from a spear (m).
const BEAR := 14.0


class Place:
	extends RefCounted
	var id := 0
	var at := Vector2.ZERO
	var turn := 0
	var hours := Hours.ALWAYS
	## Since when nobody has been there.
	var empty := 0
	## The player has taken it away; whoever is there still comes down.
	var gone := false

	## Which way they look, as Garrison.Spot.out.
	func way() -> Vector2:
		return Vector2(sin(turn * TAU / TURNS), cos(turn * TAU / TURNS))


class Plan:
	extends RefCounted
	var at := Vector2.ZERO
	var height := 0.0
	var turn := 0
	## On the ground: this cell; -1 = up on the stone.
	var cell := -1
	## "" = somebody can stand there.
	var problem := ""


var list: Dictionary[int, Place] = {}
## Grows when one comes, goes or turns.
var version := 0
var _next := 1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## What a guard there would stand on. without: the place that is there already.
func plan(p: Vector2, turn := -1, without := -1) -> Plan:
	var out := _stand(p)
	out.turn = turn if turn >= 0 else turn_of(_outwards(out))
	if out.problem != "":
		return out
	if _sim.garrison.keeps().is_empty():
		out.problem = "Najpierw zbuduj donżon: warty wyznacza się przy mapie, nad zupą"
	elif out.at.distance_to(_sim.garrison.keeps()[0].middle()) > FAR:
		out.problem = "Za daleko od donżonu. Zupa wystygłaby po drodze"
	elif near(out.at, APART, without) != null:
		out.problem = "Tu już ktoś stoi na warcie"
	elif list.size() >= MOST and without < 0:
		out.problem = "Czterdzieści miejsc wystarczy. Mewy też chcą gdzieś usiąść"
	elif out.cell < 0 and _sim.castle_ways.find(out.at, out.height) == null:
		out.problem = "Nikt tam nie wejdzie"
	elif out.cell >= 0 and not _reached(out.cell):
		out.problem = "Nie prowadzi tam żadna droga z donżonu"
	return out


func _reached(cell: int) -> bool:
	var from := _sim.routine.door_cell(_sim.garrison.keeps()[0])
	return from == cell or not _sim.paths.route(from, cell).is_empty()


## The middle of the metre there, or a little back from the edge of a tower.
func _stand(p: Vector2) -> Plan:
	var out := Plan.new()
	out.at = p
	var x := floori(p.x)
	var z := floori(p.y)
	if not _sim.region.in_bounds(x, z):
		out.problem = "Tu kończy się mapa"
		return out
	var cell := _sim.region.index(x, z)
	var stone := _sim.engines.stone(p)
	if stone >= 0:
		var tower := _sim.walls.towers.at(p)
		if tower:
			var mid := tower.middle()
			for i: int in 30:
				if tower.depth(out.at) >= 0.85:
					break
				out.at = out.at.move_toward(mid, 0.1)
			if not tower.solid() and out.at.distance_to(tower.place(tower.trapdoor())) < 0.9:
				out.problem = "Tu jest klapa: kto na niej stanie, ten zniknie"
		else:
			out.at = Walk.centre(cell, _sim.region.size)
		out.height = stone / 100.0
		if _sim.engines.near(out.at, FREE):
			out.problem = "Tu stoi machina"
		return out
	out.at = Walk.centre(cell, _sim.region.size)
	out.height = _sim.castle_ways.ground(cell)
	out.cell = cell
	if _sim.walls.has(cell):
		out.problem = "Na tym murze nie ma gdzie stanąć"
	elif not _sim.castle_ways.open(cell):
		out.problem = "Tu nie da się stanąć. Spróbuj krok dalej"
	return out


func _outwards(p: Plan) -> Vector2:
	if p.cell < 0:
		var tower := _sim.walls.towers.at(p.at)
		if tower:
			return tower.front()
		var out := _sim.garrison._outwards(_sim.region.index(floori(p.at.x), floori(p.at.y)), _sim.walls.ring_mark() != 0)
		if out != Vector2i.ZERO:
			return Vector2(out)
	var keeps := _sim.garrison.keeps()
	return p.at - keeps[0].middle() if not keeps.is_empty() else Vector2(0, 1)


static func turn_of(way: Vector2) -> int:
	return posmod(roundi(atan2(way.x, way.y) * TURNS / TAU), TURNS)


## The closest one within so many metres, null = none.
func near(p: Vector2, reach: float, without := -1) -> Place:
	var best: Place = null
	for o: Place in list.values():
		if not o.gone and o.id != without and o.at.distance_to(p) < reach and (best == null or o.at.distance_to(p) < best.at.distance_to(p)):
			best = o
	return best


# --- what the player wants ----------------------------------------------------------------------------------

func add(p: Vector2, turn := -1, hours := Hours.ALWAYS) -> int:
	var all := plan(p, turn)
	if all.problem != "":
		_sim.events.command_failed.emit(all.problem)
		return -1
	var one := Place.new()
	one.id = _next
	_next += 1
	one.at = all.at
	one.turn = all.turn
	one.hours = hours as Hours
	one.empty = -1  # before all others
	list[one.id] = one
	version += 1
	_sim.garrison.first_place()
	_sim.garrison.hurry_to(one)
	return one.id


func turn_to(id: int, turn: int) -> void:
	if list.has(id):
		list[id].turn = posmod(turn, TURNS)
		version += 1


func set_hours(id: int, hours: int) -> void:
	if list.has(id):
		list[id].hours = clampi(hours, 0, HOURS.size() - 1) as Hours


func remove(id: int) -> void:
	if list.has(id):
		list[id].gone = true
		_sim.garrison.leaves_place(id)
		clear_up()


## Those taken away where nobody is left.
func clear_up() -> void:
	for id: int in list.keys():
		if list[id].gone and not _sim.garrison.posts.values().any(func(p: Garrison.Post) -> bool: return p.key == Garrison.PLACES - id):
			list.erase(id)
			version += 1


# --- who stands there ---------------------------------------------------------------------------------------

func wanted(p: Place) -> bool:
	return not p.gone and (p.hours == Hours.ALWAYS or (p.hours == Hours.NIGHT) == _sim.watch.is_night())


## What to stand on there today. null = there is nothing just now.
func spot(p: Place) -> Garrison.Spot:
	var on := _stand(p.at)
	if on.problem != "":
		return null
	var s := Garrison.Spot.new()
	s.does = Garrison.Does.POST
	s.index = p.id
	s.at = on.at
	s.height = on.height
	s.out = p.way()
	if on.cell >= 0:
		s.foot = on.cell
		s.looked = true
	return s


## Somebody with a spear is that close.
func guarded(at: Vector2, reach: float) -> bool:
	for id: int in list:
		if list[id].at.distance_to(at) < reach and _sim.garrison.guard_at(id):
			return true
	return false


func to_array() -> Array:
	var out: Array = [_next]
	for p: Place in list.values():
		out.append([p.id, p.at.x, p.at.y, p.turn, p.hours, p.empty, 1 if p.gone else 0])
	return out if out.size() > 1 or _next > 1 else []


func from_array(a: Array) -> void:
	list.clear()
	version += 1
	_next = int(a[0]) if not a.is_empty() else 1
	for one: Array in a.slice(1):
		var p := Place.new()
		p.id = int(one[0])
		p.at = Vector2(float(one[1]), float(one[2]))
		p.turn = int(one[3])
		p.hours = int(one[4]) as Hours
		p.empty = int(one[5])
		p.gone = int(one[6]) == 1
		list[p.id] = p
