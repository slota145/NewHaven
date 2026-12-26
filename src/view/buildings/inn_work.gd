class_name InnWork
extends RefCounted
## Where everybody at the inn is and what they do, by seconds, like TavernWork: the innkeeper draws beer on the porch and carries
## it to whoever sits in the yard, the other one bakes pies in the round bakehouse. Guests play draughts and skittles, dance,
## chat under the linden tree and fall asleep in the armchair; children build towers of mugs. In the rain and in winter all of
## it moves inside, only the skittles have to wait. Places are in the building before turning (the door to +z).

## Poses of citizen.gdshader.
const PONDER := 196.0
const BOWL := 198.0
const CHEER := 200.0
const SLUMP := 201.0
const ASLEEP := 202.0
const BUILD := 204.0
const SIP := 206.0
const LAST := 208.0

const Y := BuildingModels.FLOOR_Y
const FLOOR := InnModels.FLOOR
const AT_TAP := Vector3(-1.55, 1.62, 180)
const ON_STEPS := Vector3(0.0, 2.9, 0)
const AT_OVEN := Vector3(5.3, 0.78, 180)
const PAST_WOOD := Vector3(3.72, 2.0, 0)
const PIE_AT := Vector3(4.25, 4.75, -90)
const BEHIND_BAR := Vector3(-4.4, -2.2, 90)
const AT_HEARTH := Vector3(1.2, -2.75, 180)
const TURN := 24.0
const DRAWS := 9.0
const BAKE := 46.0
const DOOR_CELL := Vector2(0.0, 7.3)
const DANCE_AT := Vector2(-1.55, 3.75)
const DANCE_IN := Vector2(-1.75, -1.75)
## Where the tray goes: the places it is for, and where one stands.
const STOPS: Array[Array] = [[[0, 1, 2, 3, 15], Vector3(1.2, 4.35, 50)], [[4, 5], Vector3(-2.1, 4.85, 0)], [[6, 7], Vector3(-3.75, 6.05, -140)]]
## A throw at the skittles (s): to the line, the throw, when the ball leaves the hand and reaches the pins, joy or sorrow,
## and when the pins stand again.
const CYCLE := 14.0
const READY := 1.8
const RELEASE := 2.9
const HIT := 4.5
const JOY := 4.9
const BACK := 9.0
const SET_UP := 12.0
const WAIT := Vector4(5.0, InnModels.ALLEY_FLOOR, -4.98, -PI * 0.5)
## The draughts board: seconds between two moves.
const MOVE := 11.0
const TOWER_AT := Vector2(1.98, 3.72)
const TOWER_IN := Vector2(0.55, -2.25)
const TOWER := 7
const TOWER_TIME := 40.0


## Place of a seat: x, height of the seat (or of the floor), z and the direction in radians.
static func seat(place: int, inside: bool) -> Vector4:
	if place < TavernLife.INN_SEATS:
		@warning_ignore("integer_division")
		var along := 0.5 if (place / 2) % 2 else -0.5
		var out := TavernModels.BENCH_AWAY * (1.0 if place % 2 else -1.0)
		var t := InnModels.TABLE_IN if inside else InnModels.TABLE
		return Vector4(t.x + along, (FLOOR if inside else Y) + TavernModels.BENCH, t.y + out, PI if out > 0.0 else 0.0)
	var side := 1.0 if place % 2 else -1.0
	match place:
		4, 5:
			var t := InnModels.DRAUGHTS_IN if inside else InnModels.DRAUGHTS
			return Vector4(t.x + side * InnModels.BOARD_AWAY, (FLOOR if inside else Y) + TavernModels.BENCH, t.y, -side * PI * 0.5)
		6, 7:
			if inside:
				return Vector4(InnModels.BENCH_IN.x - 0.05, FLOOR + InnModels.BENCH, InnModels.BENCH_IN.y + side * 0.3, -PI * 0.5 + side * 0.35)
			var a := 0.42 + side * 0.36
			var at := InnModels.LINDEN + Vector3(sin(a), 0, cos(a)) * InnModels.BENCH_R
			return Vector4(at.x, Y + InnModels.BENCH, at.z, a - side * 0.3)
		TavernLife.STOOL:
			if inside:
				return Vector4(InnModels.STOOL_IN.x, FLOOR + 0.45, InnModels.STOOL_IN.y, PI - 0.5)
			return Vector4(InnModels.STOOL.x, FLOOR + 0.45, InnModels.STOOL.y, 0.3)
		9, 10:
			var at := DANCE_IN if inside else DANCE_AT
			return Vector4(at.x + side * 0.36, FLOOR if inside else Y, at.y, -side * PI * 0.5)
		11, 12:
			# in the rain they sit at the bar instead
			if inside:
				return Vector4(-3.0, FLOOR + 0.45, -2.04 + side * 0.31, -PI * 0.5)
			return WAIT
		TavernLife.ARMCHAIR:
			if inside:
				return Vector4(InnModels.CHAIR_IN.x, FLOOR + InnModels.BENCH, InnModels.CHAIR_IN.y, 0.95)
			return Vector4(InnModels.CHAIR.x, Y + InnModels.BENCH, InnModels.CHAIR.y, 0.0)
		14:
			if inside:
				return Vector4(0.2, FLOOR, -2.35, PI * 0.45)
			return Vector4(1.6, Y, 3.68, PI * 0.5)
	if inside:
		return Vector4(InnModels.TABLE_IN.x - 1.28, FLOOR, InnModels.TABLE_IN.y, PI * 0.5)
	return Vector4(InnModels.TABLE.x - 1.28, Y, InnModels.TABLE.y, PI * 0.5)


## Where the mug or the plate of a place stands (Vector3.INF = they have nothing before them).
static func setting(place: int, inside: bool) -> Vector3:
	var s := seat(place, inside)
	var level := FLOOR if inside else Y
	if place < TavernLife.INN_SEATS or place == 15:
		return Vector3(s.x + sin(s.w) * 0.46, level + TavernModels.TABLE_TOP, s.z + cos(s.w) * 0.46)
	match place:
		4, 5:
			var side := 1.0 if place == 5 else -1.0
			var t := InnModels.DRAUGHTS_IN if inside else InnModels.DRAUGHTS
			return Vector3(t.x + side * 0.29, level + InnModels.BOARD_TOP, t.y + side * 0.29)
		6, 7:
			var side := 1.0 if place == 7 else -1.0
			if inside:
				return Vector3(s.x, s.y, InnModels.BENCH_IN.y + side * 0.54)
			var a := 0.42 + side * 0.76
			return Vector3(InnModels.LINDEN.x + sin(a), s.y, InnModels.LINDEN.z + cos(a))
		11, 12:
			return Vector3(-3.55, FLOOR + 1.0, s.z) if inside else Vector3.INF
		TavernLife.ARMCHAIR:
			var right := Vector2(cos(s.w), -sin(s.w)) * 0.55
			return Vector3(s.x + right.x, level, s.z + right.y)
		14:
			return Vector3(s.x, s.y, s.z - 0.4)
	return Vector3.INF


## From before the steps to the seat.
static func way(place: int, inside: bool) -> PackedVector2Array:
	var s := seat(place, inside)
	var end := Vector2(s.x, s.z)
	var out: PackedVector2Array = [DOOR_CELL]
	if inside:
		out.append_array([Vector2(0.45, 3.4), Vector2(0.2, 0.9), Vector2(0.0, -0.45)])
		match place:
			0, 2:
				out.append_array([Vector2(0.35, -1.9), Vector2(end.x, -2.35)])
			1, 3:
				out.append(Vector2(end.x, -0.35))
			4, 5, 13, 14:
				out.append(Vector2(-0.9, -2.4))
				if place == 4:
					out.append(Vector2(-2.7, -2.7))
			6, 7:
				out.append_array([Vector2(0.4, -2.2), Vector2(2.4, -2.5)])
		out.append(end)
		return out
	match place:
		0, 2:
			out.append_array([Vector2(0.6, 4.6), Vector2(1.3, 4.0), Vector2(end.x, 4.05)])
		1, 3:
			out.append_array([Vector2(0.7, 6.4), Vector2(end.x, 6.3)])
		4:
			out.append_array([Vector2(-0.9, 6.5), Vector2(-2.78, 6.45)])
		5:
			out.append(Vector2(-0.6, 5.8))
		6, 7:
			out.append_array([Vector2(-0.6, 4.9), Vector2(-3.0, 4.75), Vector2(-3.5, 5.3)])
		TavernLife.STOOL:
			out.append_array([Vector2(0.45, 3.4), Vector2(0.0, 1.5), Vector2(-2.2, 1.3)])
		9, 10:
			out.append(Vector2(-0.3, 4.6))
		11, 12:
			# around the right side of the house
			out.append_array([Vector2(1.1, 3.75), Vector2(5.4, 3.75), Vector2(7.2, 3.0), Vector2(7.25, -1.7), Vector2(7.0, -4.3), Vector2(6.2, -4.85)])
		TavernLife.ARMCHAIR:
			out.append_array([Vector2(0.7, 4.6), Vector2(1.2, 3.95), Vector2(2.7, 3.6)])
		14:
			out.append(Vector2(0.6, 4.2))
		15:
			out.append(Vector2(0.6, 5.6))
	out.append(end)
	return out


## Ticks for the way: who plays skittles goes all around the house.
static func steps(place: int, inside: bool) -> float:
	return 30.0 if not inside and place in [11, 12] else float(TavernLife.STEPS)


## Height at a point of the plot, up the steps of the porch; `below` = the street before it.
static func height(p: Vector2, below: float) -> float:
	if p.y > 6.6:
		return lerpf(Y, below, smoothstep(6.6, 7.2, p.y))
	if p.x > InnModels.PORCH.end.x or p.y < InnModels.HALL.position.y:
		return lerpf(Y, InnModels.ALLEY_FLOOR, smoothstep(-4.3, -4.7, p.y)) if p.y < 0.0 else Y
	return lerpf(FLOOR, Y, smoothstep(2.0, 2.7, p.y))


# --- the innkeepers -----------------------------------------------------------------------------------------

static func _stop(sim: Simulation, b: Building, time: float) -> int:
	var first := floori(time / TURN)
	for i: int in STOPS.size():
		var stop := posmod(first + i, STOPS.size())
		for place: int in STOPS[stop][0]:
			if sim.tavern.at_place(b.id, place):
				return stop
	return -1


## Whether the pie is carried to the table in this round, and where the baker is: 0 = at the oven, 1..3 = on the way.
static func _pie(sim: Simulation, b: Building, time: float) -> int:
	var t := fposmod(time, BAKE)
	if t < 32.0:
		return 0
	for place: int in TavernLife.INN_SEATS:
		if sim.tavern.at_place(b.id, place):
			return 1 if t < 34.5 or t >= 42.5 else 2
	return 0


## Where the innkeeper of a turn stands: x, z, degrees.
static func place(sim: Simulation, b: Building, turn: int, time: float) -> Vector3:
	if sim.tavern.indoors():
		return BEHIND_BAR if turn == 0 else AT_HEARTH
	if turn == 0:
		var t := fposmod(time, TURN)
		var stop := _stop(sim, b, time)
		if stop < 0 or t < DRAWS:
			return AT_TAP
		# down the steps, not over the railing
		return ON_STEPS if t < DRAWS + 2.2 or t > TURN - 2.6 else STOPS[stop][1]
	return [AT_OVEN, PAST_WOOD, PIE_AT][_pie(sim, b, time)]


static func pose(sim: Simulation, b: Building, turn: int, time: float) -> float:
	var at := place(sim, b, turn, time)
	match at:
		AT_TAP:
			return TavernWork.DRAW + fposmod(time / 4.5, 1.0) * 0.998
		BEHIND_BAR:
			return TavernWork.WIPE + fposmod(time / 2.4, 1.0) * 0.998 if fposmod(time, 17.0) < 9.0 else 0.0
		AT_OVEN, AT_HEARTH:
			return 9.0 + fposmod(time / 1.4, 1.0)
		ON_STEPS, PAST_WOOD:
			return 0.0
	return TavernWork.REACH + fposmod(time / 2.6, 1.0)


static func carries(sim: Simulation, b: Building, turn: int, time: float) -> StringName:
	if sim.tavern.indoors():
		return &""
	if turn == 0:
		var t := fposmod(time, TURN)
		return &"tray" if t >= DRAWS and t < TURN - 2.6 and _stop(sim, b, time) >= 0 else &""
	return &"pie" if _pie(sim, b, time) > 0 and fposmod(time, BAKE) < 38.0 else &""


## Height of the floor under an innkeeper over the plot.
static func floor_at(at: Vector3) -> float:
	return height(Vector2(at.x, at.y), Y) - Y


# --- the guests ---------------------------------------------------------------------------------------------

## Pose of somebody at a place (see TavernWork.guest_pose; those at the skittles: bowler()).
static func guest_pose(place: int, good: StringName, company: bool, inside: bool, time: float, beat: float) -> float:
	match place:
		4, 5:
			return PONDER + fposmod(time / MOVE + (0.5 if place == 5 else 0.0), 1.0) * 0.998
		11, 12:
			if not inside:
				return 0.0
			return TavernWork.MUG + fposmod(time / 5.4 + place * 0.37, 1.0) * 0.99 if good != &"" else TavernWork.SITTING
		TavernLife.ARMCHAIR:
			return ASLEEP + fposmod(time / 4.6, 1.0) * 0.998
		14:
			return BUILD + fposmod(time / (TOWER_TIME / (TOWER + 3)), 1.0) * 0.998
		15:
			return SIP + fposmod(time / 6.0, 1.0) * 0.998 if good != &"" else 0.0
	return TavernWork.guest_pose(place, good, company, false, time, beat)


static func sits(pose_now: float) -> bool:
	return TavernWork.sits(pose_now) or pose_now >= PONDER and pose_now < BOWL or pose_now >= ASLEEP and pose_now < BUILD


static func lifts(pose_now: float) -> bool:
	return TavernWork.lifts(pose_now) or pose_now >= SIP and pose_now < LAST


# --- skittles -----------------------------------------------------------------------------------------------

## How many pins fall in a throw. Nearly always one stays.
static func falls(throw: int) -> int:
	return [8, 7, 8, 9, 8, 3, 8, 9, 6, 8][absi(hash(throw * 31 + 5)) % 10]


## Where one of the two is and the pose; `other` = somebody plays with them.
static func bowler(place_: int, other: bool, time: float) -> Array:
	var throw := floori(time / CYCLE)
	var t := fposmod(time, CYCLE)
	var turn := not other or (throw + place_) % 2 == 0
	var line := Vector4(InnModels.THROW_X, InnModels.ALLEY_FLOOR, InnModels.LANE_Z, -PI * 0.5)
	var joy := falls(throw) == 9
	if not turn:
		return [WAIT, 70.0 + fposmod(t * 1.6, 1.0) * 0.998 if joy and t > JOY and t < BACK else 0.0]
	if t < READY:
		var share := t / READY
		var at := WAIT.lerp(line, share)
		return [Vector4(at.x, at.y, at.z, atan2(line.x - WAIT.x, line.z - WAIT.z)) if share < 0.8 else at, 1.0 + fposmod(share * 1.2, 1.0) * 0.998]
	if t < JOY:
		return [line, BOWL + clampf((t - READY) / (JOY - READY), 0.0, 1.0) * 0.998]
	if t < BACK:
		return [line, (CHEER + fposmod((t - JOY) / 0.9, 1.0) * 0.99) if joy else SLUMP + (t - JOY) / (BACK - JOY) * 0.99]
	if t < BACK + READY:
		var share := (t - BACK) / READY
		var at := line.lerp(WAIT, share)
		return [Vector4(at.x, at.y, at.z, atan2(WAIT.x - line.x, WAIT.z - line.z)) if share < 0.8 else at, 1.0 + fposmod(share * 1.2, 1.0) * 0.998]
	return [WAIT, 0.0]


## The nine pins of a throw at a moment.
static func pins(time: float, plays: bool) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var throw := floori(time / CYCLE)
	var t := fposmod(time, CYCLE)
	var down := falls(throw) if plays else 0
	for i: int in 9:
		# a square on its corner
		@warning_ignore("integer_division")
		var a := i / 3 - 1
		var b := i % 3 - 1
		var at := Vector3(InnModels.PINS_X + (a + b) * -0.2, InnModels.ALLEY_FLOOR, InnModels.LANE_Z + (a - b) * 0.2)
		var turn := Basis.IDENTITY
		# the last ones to fall are at the back corner and the sides
		var order: int = [2, 1, 6, 0, 3, 5, 7, 4, 8][i]
		var since := t - HIT - order * 0.045
		if order < down and since > 0.0 and t < SET_UP:
			var fall := minf(since / 0.35, 1.0)
			var to := -PI * 0.5 + (absi(hash(Vector2i(throw, i))) % 100 / 50.0 - 1.0) * 1.2
			var axis := Vector3(cos(to), 0, -sin(to))
			turn = Basis(axis, fall * fall * PI * 0.5)
			at += Vector3(sin(to), 0, cos(to)) * 0.22 * minf(since / 0.7, 1.0) + Vector3(0, 0.05 * fall, 0)
		elif order < down and t >= SET_UP:
			at.y += 0.3 * (1.0 - smoothstep(SET_UP, SET_UP + 0.9, t))
		out.append(Transform3D(turn, at))
	return out


## The ball, or where it waits in the gutter (then w of the second value is 0).
static func ball_at(time: float) -> Transform3D:
	var t := fposmod(time, CYCLE)
	if t < RELEASE or t > SET_UP:
		return Transform3D(Basis.IDENTITY, Vector3(5.98, 0.78, InnModels.ALLEY.position.y + 0.23))
	var share := (t - RELEASE) / (HIT - RELEASE)
	var x := lerpf(InnModels.THROW_X - 0.7, InnModels.PINS_X + 0.4, share)
	x = maxf(x, InnModels.PINS_X - 0.85)
	return Transform3D(Basis(Vector3.BACK, (InnModels.THROW_X - x) / 0.11), Vector3(x, InnModels.ALLEY_FLOOR + 0.11, InnModels.LANE_Z + 0.05 * sin(share * 2.0)))


static func pin(m: MeshBuilder, at: Vector3) -> void:
	var white := Color("#f3ead6", 0.0)
	for part: Array in [[0.045, 0.0, 0.06, white], [0.06, 0.06, 0.2, white], [0.034, 0.2, 0.27, white], [0.038, 0.225, 0.25, Color("#b5412f", 0.0)], [0.043, 0.27, 0.35, white]]:
		var r: float = part[0]
		m.box(at + Vector3(-r, part[1], -r), at + Vector3(r, part[2], r), part[3], true)


static func ball(m: MeshBuilder, at: Vector3, which := 0) -> void:
	var c := [Color("#7a4a2c", 0.0), Color("#5e3a26", 0.0), Color("#8c5a34", 0.0)][which % 3] as Color
	m.box(at + Vector3(-0.1, -0.065, -0.065), at + Vector3(0.1, 0.065, 0.065), c, true)
	m.box(at + Vector3(-0.065, -0.1, -0.065), at + Vector3(0.065, 0.1, 0.065), c, true)
	m.box(at + Vector3(-0.065, -0.065, -0.1), at + Vector3(0.065, 0.065, 0.1), c, true)
	m.box(at + Vector3(-0.03, 0.1, -0.03), at + Vector3(0.03, 0.102, 0.03), WorkshopModels.HOLE)


# --- small things -------------------------------------------------------------------------------------------

## Mugs of the child's tower (the top ones fall when it gets too brave): their places around the foot.
static func tower(time: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var step := TOWER_TIME / (TOWER + 3)
	var t := fposmod(time, TOWER_TIME)
	var n := mini(floori(t / step), TOWER)
	var crash := t - (TOWER + 1) * step
	for i: int in n:
		var at := Vector3(0.012 * sin(i * 2.4), i * 0.115, 0.012 * cos(i * 1.7))
		var turn := Basis(Vector3.UP, i * 0.8)
		if crash > 0.0 and i > 0:
			var a := i * 2.1
			var k := minf(crash / 0.5, 1.0)
			at = at.lerp(Vector3(sin(a) * (0.12 + 0.035 * i), 0.05, cos(a) * (0.12 + 0.035 * i)), k)
			at.y = lerpf(i * 0.115, 0.05, k * k)
			turn = Basis(Vector3(cos(a), 0, -sin(a)), k * PI * 0.5) * turn
		else:
			# it sways a little
			at.x += 0.004 * i * sin(time * 2.3)
		out.append(Transform3D(turn, at))
	return out


## The pieces on the board after so many moves: [white?, place over the board].
static func pieces(time: float) -> Array[Array]:
	var out: Array[Array] = []
	var moves := floori(time / MOVE * 2.0)
	var game := posmod(moves, 24)
	for side: int in 2:
		for i: int in 8:
			# a few are taken as the game goes on
			if i < floori((game - side) / 5.0):
				continue
			@warning_ignore("integer_division")
			var row := i / 4
			var column := (i % 4) * 2 + row % 2
			var ahead := clampi(floori((game - i * 2 - side) / 6.0) + 1, 0, 2) if game > i * 2 + side else 0
			var x := -0.21 + (row + ahead) * 0.06
			var z := -0.21 + posmod(column + ahead, 8) * 0.06
			out.append([side == 0, Vector3(x, 0.024, z) if side == 0 else Vector3(-x, 0.024, -z)])
	return out


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"pin":
			pin(m, Vector3.ZERO)
		&"skittle_ball":
			ball(m, Vector3.ZERO)
		&"piece_white", &"piece_black":
			m.box(Vector3(-0.021, 0, -0.021), Vector3(0.021, 0.018, 0.021), Color("#f6edd8", 0.0) if what == &"piece_white" else Color("#a33a2a", 0.0))
		&"juice_mug":
			m.box(Vector3(-0.045, 0, -0.045), Vector3(0.045, 0.105, 0.045), Color("#b5653c", 0.0))
			m.box(Vector3(-0.047, 0.07, -0.047), Vector3(0.047, 0.085, 0.047), Color("#e8c28a", 0.0))
			m.box(Vector3(-0.034, 0.105, -0.034), Vector3(0.034, 0.108, 0.034), Color("#e0a43a", 0.0))
			m.box(Vector3(0.045, 0.025, -0.01), Vector3(0.078, 0.085, 0.01), Color("#a35832", 0.0), true)
		&"plate_pie":
			m.box(Vector3(-0.14, 0, -0.12), Vector3(0.14, 0.02, 0.12), Color("#e9dcc0", 0.0))
			m.box(Vector3(-0.09, 0.02, -0.06), Vector3(0.09, 0.075, 0.06), Color("#d99a45", 0.0))
			m.box(Vector3(-0.09, 0.075, -0.06), Vector3(0.09, 0.09, -0.02), Color("#b9742e", 0.0))
			m.box(Vector3(-0.09, 0.075, 0.02), Vector3(0.09, 0.09, 0.06), Color("#b9742e", 0.0))
			m.box(Vector3(0.09, 0.03, -0.05), Vector3(0.093, 0.065, 0.05), Color("#f0d27a", 0.0))
		&"pie", &"pie_whole":
			# a big round one with a lattice of dough
			var y := -0.1 if what == &"pie" else 0.0
			var crust := Color("#c98a45", 0.0)
			m.box(Vector3(-0.2, y, -0.12), Vector3(0.2, y + 0.07, 0.12), crust, true)
			m.box(Vector3(-0.12, y, -0.2), Vector3(0.12, y + 0.07, 0.2), crust, true)
			m.box(Vector3(-0.17, y, -0.17), Vector3(0.17, y + 0.068, 0.17), crust, true)
			m.box(Vector3(-0.15, y + 0.06, -0.15), Vector3(0.15, y + 0.075, 0.15), Color("#e6b04a", 0.0))
			for i: int in 3:
				var at := -0.1 + i * 0.1
				m.box(Vector3(at - 0.016, y + 0.07, -0.17), Vector3(at + 0.016, y + 0.088, 0.17), WorkshopModels._tint(crust, 0.86))
				m.box(Vector3(-0.17, y + 0.07, at - 0.016), Vector3(0.17, y + 0.086, at + 0.016), WorkshopModels._tint(crust, 0.95))
