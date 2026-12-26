class_name TavernWork
extends RefCounted
## Where everybody at the harbour tavern is and what they do, by seconds: the innkeeper draws beer at the big barrel and
## carries a tray to the tables where somebody sits, the other one wipes tables and stands in the doorway. Guests climb the
## steps, go around the tables to their seats, drink, clink mugs and tell stories. In the rain and in winter all of it
## happens inside. Places are in the building before turning (the door to +z), y above the floor of the building's plot.

## Poses of citizen.gdshader.
const FIDDLE := 186.0
const STORY := 188.0
const TOAST := 190.0
const COUPLE := 192.0
const DRAW := 194.0
const LAST := 196.0
const MUG := 76.0
const SITTING := 11.0
const WIPE := 86.0
const REACH := 64.0

const AT_TAP := Vector3(2.2, 1.66, 180)
const IN_DOOR := Vector3(-1.0, 0.95, 0)
const BEHIND_BAR := Vector3(-4.0, -4.75, 0)
const AT_KITCHEN := Vector3(4.55, -3.62, 0)
## Seconds: a round of the one with the tray (to one table, then to the other), and the way the tray is carried.
const TURN := 20.0
const DRAWS := 9.0
const DOOR_CELL := Vector2(-1.0, 7.0)
## Two who sit opposite each other: clink, one tells a story, then everybody minds their own mug.
const EVENING := 26.0
const CLINK := 4.6
const TALK := 15.0
const FLOOR := TavernModels.FLOOR
const DANCE_AT := Vector2(-1.05, 2.75)


## Place of a seat: x, height of the seat (or of the floor), z and the direction in radians.
static func seat(place: int, inside: bool) -> Vector4:
	if place == TavernLife.STOOL:
		if inside:
			return Vector4(TavernModels.STOOL_IN.x, FLOOR + TavernModels.STAGE + 0.45, TavernModels.STOOL_IN.y, 0.0)
		return Vector4(TavernModels.STOOL.x, FLOOR + 0.45, TavernModels.STOOL.y, 0.85)
	if place > TavernLife.STOOL:
		var side := 1.0 if place == TavernLife.DANCE else -1.0
		var at := Vector2(-1.1, -3.05) if inside else DANCE_AT
		return Vector4(at.x + side * 0.36, FLOOR, at.y, -side * PI * 0.5)
	@warning_ignore("integer_division")
	var table: int = place / 4
	@warning_ignore("integer_division")
	var along := 0.5 if (place / 2) % 2 else -0.5
	var out := TavernModels.BENCH_AWAY * (1.0 if place % 2 else -1.0)
	if inside:
		var t := TavernModels.TABLES_IN[table]
		return Vector4(t.x + along, FLOOR + TavernModels.BENCH, t.y + out, PI if out > 0.0 else 0.0)
	var t := TavernModels.TABLES[table]
	return Vector4(t.x + out, FLOOR + TavernModels.BENCH, t.y + along, -signf(out) * PI * 0.5)


## The plate or mug of a seat on its table.
static func setting(place: int, inside: bool) -> Vector3:
	var s := seat(place, inside)
	return Vector3(s.x + sin(s.w) * 0.46, FLOOR + TavernModels.TABLE_TOP, s.z + cos(s.w) * 0.46)


## From before the steps to the seat, around the tables.
static func way(place: int, inside: bool) -> PackedVector2Array:
	var s := seat(place, inside)
	var end := Vector2(s.x, s.z)
	var out: PackedVector2Array = [DOOR_CELL, Vector2(-1.0, 5.2), Vector2(-1.0, 4.3)]
	if inside:
		out.append_array([Vector2(-1.0, 0.2), Vector2(-1.0, -0.7)])
		if place < TavernLife.SEATS and place % 2 == 0 or place == TavernLife.STOOL:
			out.append(Vector2(-1.1, -2.9))
			out.append(Vector2(end.x, -3.0) if place < TavernLife.SEATS else Vector2(-0.6, -4.1))
		else:
			out.append(Vector2(end.x, -0.72))
	elif place == TavernLife.STOOL:
		out.append(Vector2(-2.7, 1.8))
	elif place < TavernLife.SEATS:
		var left := place < 4
		var outer := (place % 2 == 0) == left
		if outer:
			var x := end.x - 0.42 if left else end.x + 0.42
			out.append_array([Vector2(-3.3, 1.8) if left else Vector2(0.75, 2.2), Vector2(x, 1.8), Vector2(x, end.y)])
		else:
			out.append(Vector2(end.x + (0.5 if left else -0.5), end.y))
	out.append(end)
	return out


## Where on a way: x, z and the direction; share 0..1.
static func along(points: PackedVector2Array, share: float) -> Vector3:
	var whole := 0.0
	for i: int in range(1, points.size()):
		whole += points[i].distance_to(points[i - 1])
	var left := clampf(share, 0.0, 1.0) * whole
	for i: int in range(1, points.size()):
		var step := points[i] - points[i - 1]
		if left <= step.length() or i == points.size() - 1:
			var p := points[i - 1] + step.normalized() * minf(left, step.length())
			return Vector3(p.x, p.y, atan2(step.x, step.y))
		left -= step.length()
	return Vector3(points[0].x, points[0].y, 0.0)


static func length(points: PackedVector2Array) -> float:
	var whole := 0.0
	for i: int in range(1, points.size()):
		whole += points[i].distance_to(points[i - 1])
	return whole


## Height of the ground over the plot's floor at z, up the steps; `below` = the street before it.
static func height(z: float, below: float) -> float:
	return lerpf(FLOOR, below, smoothstep(5.05, 5.75, z)) if z > 5.05 else FLOOR


# --- the innkeepers -----------------------------------------------------------------------------------------

## The table to which the one with the tray goes in this round, -1 = nobody sits there.
static func _table(sim: Simulation, b: Building, time: float) -> int:
	var first := floori(time / TURN) % 2
	for i: int in 2:
		var table := (first + i) % 2
		for place: int in range(table * 4, table * 4 + 4):
			if sim.tavern.at_place(b.id, place):
				return table
	return -1


## Where the innkeeper of a turn stands: x, z, degrees.
static func place(sim: Simulation, b: Building, turn: int, time: float) -> Vector3:
	if sim.tavern.is_inn(b):
		return InnWork.place(sim, b, turn, time)
	if sim.tavern.indoors():
		return BEHIND_BAR if turn == 0 else AT_KITCHEN
	var t := fposmod(time, TURN)
	var table := _table(sim, b, time)
	if turn == 0:
		if table < 0 or t < DRAWS:
			return AT_TAP
		return Vector3(TavernModels.TABLES[table].x, 1.9, 0)
	# the other one keeps out of the way
	if t < 11.0 or table >= 0 and _table(sim, b, time + TURN) == table and t > 6.0:
		return IN_DOOR if table >= 0 or fposmod(time, 60.0) < 38.0 else _wipes(floori(time / TURN) % 2)
	return _wipes(1 - table) if table >= 0 else IN_DOOR


static func _wipes(table: int) -> Vector3:
	return Vector3(TavernModels.TABLES[table].x, 1.88, 0)


static func pose(sim: Simulation, b: Building, turn: int, time: float) -> float:
	if sim.tavern.is_inn(b):
		return InnWork.pose(sim, b, turn, time)
	var at := place(sim, b, turn, time)
	if at == AT_TAP:
		return DRAW + fposmod(time / 4.5, 1.0) * 0.998
	if at == BEHIND_BAR:
		return WIPE + fposmod(time / 2.4, 1.0) * 0.998 if fposmod(time, 17.0) < 9.0 else 0.0
	if at == AT_KITCHEN:
		return 9.0 + fposmod(time / 1.4, 1.0)
	if at == IN_DOOR:
		return 0.0
	return REACH + fposmod(time / 2.6, 1.0) if turn == 0 else WIPE + fposmod(time / 2.4, 1.0) * 0.998


static func carries(sim: Simulation, b: Building, turn: int, time: float) -> StringName:
	if sim.tavern.is_inn(b):
		return InnWork.carries(sim, b, turn, time)
	return &"tray" if turn == 0 and not sim.tavern.indoors() and fposmod(time, TURN) >= DRAWS and _table(sim, b, time) >= 0 else &""


## Out on the terrace, where one sees them although the house is shut.
static func in_open(sim: Simulation) -> bool:
	return not sim.tavern.indoors()


# --- the guests ---------------------------------------------------------------------------------------------

## Pose of somebody at a place: good = what they have been served (&"" = still waiting), company = somebody opposite has too.
static func guest_pose(place: int, good: StringName, company: bool, robbed: bool, time: float, beat: float) -> float:
	if place == TavernLife.STOOL:
		return FIDDLE + fposmod(beat, 1.0) * 0.998
	if place > TavernLife.STOOL:
		return COUPLE + fposmod(beat, 1.0) * 0.998
	if robbed:
		return STORY + fposmod(time / 2.2, 1.0) * 0.998
	if good == &"":
		return SITTING
	@warning_ignore("integer_division")
	var pair := place / 2
	var t := fposmod(time + pair * 7.7, EVENING)
	var teller := (floori((time + pair * 7.7) / EVENING) + place) % 2 == 0
	if company:
		if t < CLINK and good in TavernLife.DRINKS:
			return TOAST + t / CLINK * 0.998
		if t >= CLINK and t < TALK and teller:
			return STORY + fposmod((t - CLINK) / 5.2, 1.0) * 0.998
		if t < TALK:
			return SITTING
	return MUG + fposmod(time / 5.4 + place * 0.37, 1.0) * 0.99


static func sits(pose_now: float) -> bool:
	return pose_now >= FIDDLE and pose_now < COUPLE or pose_now >= MUG and pose_now < MUG + 2.0 or pose_now >= SITTING and pose_now < 12.0


## Whether the mug is in the hand and not on the table.
static func lifts(pose_now: float) -> bool:
	return pose_now >= MUG and pose_now < MUG + 2.0 or pose_now >= TOAST and pose_now < COUPLE or pose_now >= DRAW and pose_now < LAST


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"tray":
			m.box(Vector3(-0.3, -0.06, -0.2), Vector3(0.3, -0.03, 0.2), WorkshopModels.LIGHT, true)
			for z: float in [-0.21, 0.18]:
				m.box(Vector3(-0.31, -0.06, z), Vector3(0.31, 0.01, z + 0.03), WorkshopModels.WOOD, true)
			for i: int in 4:
				TavernModels._mug(m, Vector3(-0.17 + 0.34 * (i % 2), -0.03, -0.08 + 0.16 * (i >> 1)))
		&"table_mug":
			TavernModels._mug(m, Vector3.ZERO)
		&"plate_fish", &"plate_cheese":
			m.box(Vector3(-0.16, 0, -0.13), Vector3(0.16, 0.02, 0.13), WorkshopModels.LIGHT)
			if what == &"plate_fish":
				m.box(Vector3(-0.11, 0.02, -0.035), Vector3(0.07, 0.065, 0.035), Color("#d9924a", 0.0))
				m.box(Vector3(0.07, 0.02, -0.05), Vector3(0.12, 0.06, 0.05), Color("#c07b38", 0.0))
				m.box(Vector3(-0.12, 0.02, 0.06), Vector3(-0.02, 0.045, 0.11), Color("#6f9a3c", 0.0))
			else:
				m.box(Vector3(-0.11, 0.02, -0.07), Vector3(0.03, 0.1, 0.05), Color("#f0c64e", 0.0))
				m.box(Vector3(0.05, 0.02, -0.02), Vector3(0.12, 0.035, 0.08), Color("#f6d878", 0.0))
		&"bread_basket":
			m.box(Vector3(-0.15, 0, -0.11), Vector3(0.15, 0.07, 0.11), Color("#b98a4a", 0.0))
			for i: int in 3:
				m.box(Vector3(-0.13 + i * 0.09, 0.05, -0.08), Vector3(-0.055 + i * 0.09, 0.13, 0.08), Color("#cf9150", 0.0) if i % 2 else Color("#dba665", 0.0))
		&"bread_bit":
			m.box(Vector3(-0.05, -0.05, -0.02), Vector3(0.05, 0.05, 0.02), Color("#c98a45", 0.0), true)
			m.box(Vector3(-0.038, -0.038, -0.024), Vector3(0.038, 0.038, 0.024), Color("#f0d9a8", 0.0), true)
