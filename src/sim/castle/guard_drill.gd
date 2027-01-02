class_name GuardDrill
extends RefCounted
## Drill in front of the keep, every dry afternoon: up to two rows of three do what whoever leads calls out. One of them
## turns the wrong way, always the same one. On days that one has the night watch, the gull sees to it.

## When they are chosen, when nobody begins anything long any more, and when it takes place.
const PICKED := 5 * 60
const GATHER := 14 * 60 + 10
const DRILL := Vector2i(14 * 60 + 30, 16 * 60 + 2)
## Ticks they would like to be there before it begins.
const EARLY := 52
const ROWS := 6
const LEADER := 6
## With fewer it would be a walk.
const LEAST := 3
## Places on the ground of GuardRelief (m). The third one has the free side for turning wrongly.
const PLACES: Array[Vector2] = [Vector2(0.2, 1.2), Vector2(0.2, 0), Vector2(0.2, -1.2), Vector2(1.7, 0), Vector2(1.7, -1.2), Vector2(1.7, 1.2)]
const ODD := 0
const LEADS := Vector2(-2.4, 0)
## Children who copy everything.
const CROWD := 4
const COME := DRILL.x - 40

## Person -> part, today.
var parts: Dictionary[int, int] = {}
var day := -1
## Who turns the wrong way (0 = nobody has found out yet).
var odd := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func is_on() -> bool:
	return not parts.is_empty() and day == _sim.calendar.day(_sim.tick) and _sim.garrison.relief.ground.x >= 0


## Ticks since it began, at this (not whole) tick; negative = they still wait.
func clock(time: float) -> float:
	return time - float(_sim.tick) + _sim.calendar.minute_of_day(_sim.tick) - DRILL.x


static func stands(part: int) -> Vector2:
	return LEADS if part == LEADER else PLACES[part]


## The one who turns the wrong way is there today.
func has_odd() -> bool:
	return parts.get(odd, -1) == ODD


func choose() -> void:
	parts.clear()
	day = _sim.calendar.day(_sim.tick)
	var g := _sim.garrison
	if g.keeps().is_empty():
		return
	var who: Array[int] = []
	var leader := 0
	var rank := -1
	for id: int in g.soldiers:
		rank += 1
		var c: Citizen = _sim.population.citizens.get(id)
		# who has the night before them still sleeps, or packs
		if c == null or Garrison.has_night(rank, g.soldiers.size(), day):
			continue
		who.append(id)
		if id != odd and (leader == 0 or g.is_sergeant(c) or not g.is_sergeant(_sim.population.citizens[leader]) and g.soldiers[id].practice > g.soldiers[leader].practice):
			leader = id
	# the places the player has chosen are never empty because of a drill
	var guards := mini(g.places.list.size() * 2, ceili(who.size() * 0.5))
	if who.size() - guards < LEAST or not g.relief.find_ground():
		return
	who.erase(leader)
	parts[leader] = LEADER
	if not g.soldiers.has(odd):
		odd = who[0]
		for id: int in who:
			if g.soldiers[id].practice < g.soldiers[odd].practice:
				odd = id
	# their place is the one with room beside it; when they are not there, somebody else has it
	if who.has(odd):
		who.erase(odd)
		who.push_front(odd)
	for i: int in mini(who.size() - guards, ROWS):
		parts[who[i]] = i


## Where a child stands to copy it (-1 = not this one, or not now), and the keep.
func show_for(c: Citizen) -> Vector2i:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if c.stage != Citizen.Stage.CHILD or minute < COME or minute >= DRILL.y - 20 or not is_on():
		return Vector2i(-1, 0)
	return _sim.garrison.relief.seat(c, CROWD)


# --- save ---------------------------------------------------------------------------------------------------

func to_array() -> Array:
	return [] if day < 0 else [day, odd, parts.keys(), parts.values()]


func from_array(a: Array) -> void:
	parts.clear()
	day = -1
	odd = 0
	if a.size() < 4:
		return
	day = int(a[0])
	odd = int(a[1])
	var who: Array = a[2]
	for i: int in who.size():
		parts[int(who[i])] = int((a[3] as Array)[i])
