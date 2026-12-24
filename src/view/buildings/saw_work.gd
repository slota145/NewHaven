class_name SawWork
extends RefCounted
## What happens at the sawmill during one cycle (one log, two boards). Two people cut a log to length in the yard; the third
## turns the crank of the frame saw, which draws a log through its blades, then takes the two boards to the stack, just when
## the simulation counts them. The logs that wait and the boards that lie there are those the building really has.
## Places are in the building before turning, as in LeatherWork.

const STATION := 2
## Parts of the cycle.
const SAWN := 0.48
const STEPPED := 0.55
const TAKEN := 0.6
const ARRIVED := 0.76
const PUT := 0.82
const LENGTH := 1.75
const AT_CRANK := Vector2(1.98, SawmillModels.BLADE_Z)
const AT_BED := Vector2(1.45, -1.1)
## The stack of boards: in the lean-to, or under the big roof where there is none.
const STACK_Z := -0.75
const ANNEX_X := 5.3
const OLD_X := 2.75
const BOARDS_WIDE := 4
const LAYER := 0.1
## Poses of citizen.gdshader.
const CRANKS := 48.0
const CARRIES := 15.0
## Seconds of one turn of the crank.
const TURN := 1.5
## Logs waiting: how much wood each stands for, and how many find room (rows of 5, 4 and 3).
const WOOD_EACH := 2
const LOGS_MOST := 12


## Sharpening: the stump at the grindstone and how high it is. Of every ROUND seconds the first are at the stone, then
## the blade is looked at.
const AT_STONE := Vector2(4.75, -4.02)
const STUMP := 0.42
const GRIND := 156
const LOOKS := 114
const ROUND := 9.0
const GROUND := 6.6
const SPARKS := 14


static func stack_x(annex: bool) -> float:
	return ANNEX_X if annex else OLD_X


## Where the third sawyer is: x, z and the direction (degrees), as in BuildingDef.work_spots.
static func place(p: float, annex: bool) -> Vector3:
	var stand := Vector2(stack_x(annex) - 0.95, STACK_Z)
	if p < SAWN:
		return _spot(AT_CRANK, -90.0)
	if p < STEPPED:
		return _spot(AT_CRANK.lerp(AT_BED, smoothstep(SAWN, STEPPED, p)), -90.0)
	if p < TAKEN:
		return _spot(AT_BED, -90.0)
	if p < ARRIVED:
		return _spot(AT_BED.lerp(stand, (p - TAKEN) / (ARRIVED - TAKEN)), 90.0)
	if p < PUT:
		return _spot(stand, 90.0)
	return _spot(stand.lerp(AT_CRANK, (p - PUT) / (1.0 - PUT)), -90.0)


static func pose(p: float, annex: bool, seconds: float) -> float:
	if p < SAWN:
		return CRANKS + fposmod(seconds / TURN, 1.0) * 0.998
	var walks := p < STEPPED or p >= TAKEN and p < ARRIVED or p >= PUT
	if walks:
		var from := AT_CRANK if p < STEPPED else AT_BED if p < ARRIVED else Vector2(stack_x(annex) - 0.95, STACK_Z)
		var at := place(p, annex)
		var step := fposmod(from.distance_to(Vector2(at.x, at.y)) / 0.7, 1.0) * 0.99
		return (CARRIES if p >= TAKEN and p < ARRIVED else 1.0) + step
	return CARRIES


## How much of the two boards is in the hands (0 = lies there), and whether they lie on the stack already.
static func held(p: float) -> Vector2:
	if p < TAKEN:
		return Vector2(smoothstep(STEPPED, TAKEN, p), 0.0)
	return Vector2(1.0 - smoothstep(ARRIVED, PUT, p), 1.0)


## Place of a board in the stack; boards are counted from the floor.
static func board(i: int, annex: bool) -> Transform3D:
	@warning_ignore("integer_division")
	return Transform3D(Basis.IDENTITY, Vector3(stack_x(annex) + (i % BOARDS_WIDE - 1.5) * 0.285, BuildingModels.FLOOR_Y + 0.1 + i / BOARDS_WIDE * LAYER, STACK_Z + 0.03 * (i * 7 % 3 - 1)))


## Logs and boards in stock.
static func stock(b: Building, annex: bool) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in mini(ceili(b.input.get(&"wood", 0) / float(WOOD_EACH)), LOGS_MOST):
		var row := 0 if i < 5 else 1 if i < 9 else 2
		var place_ := i - [0, 5, 9][row] as int
		out.append([&"mill_log", _log(Vector3(1.0 + 0.1 * (i % 2), BuildingModels.FLOOR_Y + 0.27 + row * 0.44, 1.6 + place_ * 0.56 + row * 0.28), 2.4)])
	for i: int in b.output.get(&"planks", 0) as int:
		var at := board(i, annex)
		out.append([&"mill_board", at])
		if i % BOARDS_WIDE == 0:
			# the air must get between the layers
			for z: float in [-0.55, 0.55]:
				out.append([&"mill_stick", Transform3D(Basis.IDENTITY, Vector3(stack_x(annex), at.origin.y - 0.045, STACK_Z + z))])
	return out


## The log in the yard and the frame saw. cranked: the third sawyer is there (otherwise the frame stands still).
static func things(p: float, active: bool, working: bool, cranked: bool, seconds: float) -> Array[Array]:
	var out: Array[Array] = []
	var turns := cranked and working and p < SAWN
	var a := -fposmod(seconds / TURN, 1.0) * TAU if turns else 0.0
	var crank := SawmillModels.CRANK
	out.append([&"mill_crank", Transform3D(Basis(Vector3.BACK, a), crank)])
	var sash := Vector3(SawmillModels.BED_X, 1.2 + SawmillModels.ARM * sin(a), SawmillModels.BLADE_Z)
	out.append([&"mill_sash", Transform3D(Basis.IDENTITY, sash)])
	var pin := crank + Vector3(cos(a), sin(a), 0) * SawmillModels.ARM
	out.append([&"mill_rod", GranaryWork.between(pin, sash + Vector3(0.7, 0.68, 0))])
	if not active:
		return out
	# the frame saw: the log goes through the blades towards the door side
	var high := SawmillModels.BED_Y + 0.27
	if not cranked or p < STEPPED:
		var through := clampf(p / SAWN, 0.0, 1.0) * LENGTH if cranked else 0.0
		var at := Vector3(SawmillModels.BED_X, high, SawmillModels.BLADE_Z)
		if through < LENGTH - 0.01:
			out.append([&"mill_log", Transform3D(Basis.from_scale(Vector3(1, 1, LENGTH - through)), at - Vector3(0, 0, LENGTH - through))])
		if through > 0.01:
			out.append([&"mill_sawn", Transform3D(Basis.from_scale(Vector3(1, 1, through)), at)])
	# in the yard: the cut gets deeper, at last the log falls apart
	var cut := Vector3(-1.85, 1.08, 2.6)
	var tilt := 0.16 * smoothstep(0.93, 0.98, p)
	for side: float in [-1.0, 1.0]:
		var ahead := Basis(Vector3.UP, side * PI * 0.5)
		out.append([&"mill_log", Transform3D(Basis(Vector3.BACK, side * tilt) * ahead * Basis.from_scale(Vector3(0.88, 0.88, 1.4)), cut - Vector3(0, tilt * 0.9, 0))])
	if p < 0.93:
		out.append([&"mill_kerf", Transform3D(Basis.from_scale(Vector3(1, 0.02 + 0.47 * p / 0.93, 0.86)), cut + Vector3(0, 0.243, 0))])
	return out


## The two boards on their way: [from, to] of each, when nobody holds them.
static func carried(b: Building, p: float, annex: bool) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var lies := held(p).y > 0.5
	for i: int in 2:
		out.append(board((b.output.get(&"planks", 0) as int) + i, annex) if lies
			else Transform3D(Basis.IDENTITY, Vector3(SawmillModels.BED_X - 0.15 + i * 0.3, SawmillModels.BED_Y + 0.05, SawmillModels.BLADE_Z + LENGTH * 0.5)))
	return out


static func _spot(at: Vector2, look: float) -> Vector3:
	return Vector3(at.x, at.y, look)


## A log that lies along x, from its left end.
static func _log(at: Vector3, length: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(1, 1, length)), at)


# --- the grindstone -----------------------------------------------------------------------------------------

## Without wood there is time for the saws.
static func sharpens(seconds: float) -> bool:
	return fposmod(seconds, ROUND) < GROUND


static func sharpening_pose(seconds: float) -> float:
	var t := fposmod(seconds, ROUND)
	return GRIND + fposmod(t / 1.1, 1.0) * 0.998 if t < GROUND else LOOKS + (t - GROUND) / (ROUND - GROUND) * 0.998


## The stone (it stands still when nobody is there), the blade on it and the sparks.
static func stone(somebody: bool, seconds: float) -> Array[Array]:
	var out: Array[Array] = []
	var t := fposmod(seconds, ROUND)
	var grinds := somebody and t < GROUND
	out.append([&"mill_stone", Transform3D(Basis(Vector3.RIGHT, fposmod(seconds * 9.0, TAU) if grinds else 0.4), SawmillModels.STONE)])
	if not grinds:
		return out
	var touch := SawmillModels.STONE + Vector3(0, 0.29, -0.25)
	var slide := 0.24 * sin(t / 1.1 * TAU)
	out.append([&"mill_blade", Transform3D(Basis(Vector3.RIGHT, -0.75), touch + Vector3(slide, 0.02, -0.02))])
	for i: int in SPARKS:
		# each flies for half a second, then again somewhere else
		var beat := seconds * 2.1 + i / float(SPARKS)
		var age := fposmod(beat, 1.0) * 0.48
		var h := hash(Vector2i(i, floori(beat)))
		var speed := Vector3(((h & 63) / 63.0 - 0.5) * 1.6, 1.3 + ((h >> 6) & 63) / 63.0 * 1.5, 1.0 + ((h >> 12) & 63) / 63.0 * 1.6)
		var at := touch + speed * age + Vector3(0, -4.9 * age * age, 0)
		var way := (speed + Vector3(0, -9.8 * age, 0)).normalized()
		out.append([&"spark", Transform3D(Basis.looking_at(way, Vector3.UP).scaled(Vector3.ONE * (1.0 - age)), at)])
	return out


## The blade in the hand of somebody who looks at it (from the feet).
static func looked_at(pose_now: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.5), PersonPose.hand(1, PersonPose.proud(pose_now - LOOKS)) + Vector3(-0.3, 0.02, 0.05))
