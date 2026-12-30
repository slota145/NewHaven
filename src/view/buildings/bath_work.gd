class_name BathWork
extends RefCounted
## Who does what at the bathhouse. The first keeper fills a pail at the channel, carries it up to the stove, pours it over the
## hot stones, and off goes the steam. The second one folds towels at the table, brings some to those who sit on the edge
## of the deck, and mops up after everybody. Guests in long robes sit with their feet in the water or in it up to the
## shoulders; one sleeps with a towel on the head, one needs half an evening to get in (a toe first), a child sails a ship.
## Places are in the building before turning.

## Poses of citizen.gdshader.
const TOE := 260
const SOAK := 262
const DOZE := 264
const DANGLE := 266
const LAST := 268
const BEND := 21
const POUR := 140
const WIPE := 86
const BUSY := 9
const HOLD := 15
const KNEEL := 60
## Seconds of one round of the first and of the second keeper.
const ROUND := 34.0
const ROUND_2 := 46.0
const DRAWN := 0.26
const POURED := 0.62
const FOLDED := 0.36
const GIVEN := 0.66
const AT_DRAW := Vector3(4.02, 3.35, -90)
const AT_STONES := Vector3(4.42, -0.95, 90)
const AT_TABLE := Vector3(1.4, -0.58, 180)
const GIVES := Vector3(0.02, 1.0, -90)
const MOPS := Vector3(3.7, 0.55, 70)
## How long pouring goes on, as a share of the round.
const POURS := 0.2
const DOOR := Vector2(5.4, 6.9)
## Height of the hips of those who sit in the water, and in the tub.
const IN_WATER := 0.2
const IN_TUB := 0.98
## The toy ship goes round here.
const SHIP := Vector2(-2.35, 4.15)
const TUB_AT := 0.62


static func place(turn: int, time: float, guests: bool) -> Vector3:
	var p := part(turn, time)
	if turn:
		return AT_TABLE if p < FOLDED else GIVES if p < GIVEN and guests else MOPS
	return AT_DRAW if p < DRAWN else AT_STONES if p < POURED else Vector3(4.42, -0.95, 60)


static func part(turn: int, time: float) -> float:
	return fposmod(time / (ROUND_2 if turn else ROUND), 1.0)


static func pose(turn: int, time: float, guests: bool) -> float:
	var p := part(turn, time)
	if turn:
		return BUSY + fmod(time / 1.7, 1.0) * 0.998 if p < FOLDED else HOLD + 0.002 if p < GIVEN and guests else HarbourWork.mopping(1, time)
	if p < DRAWN:
		return BEND + (0.5 + 0.5 * sin(time * 1.6)) * 0.99
	if p < POURED:
		return POUR + fmod(time / 3.4, 1.0) * 0.998 if p > POURED - POURS else 0.0
	return WIPE + fmod(time / 2.4, 1.0) * 0.998


## On the way from one place to the next.
static func carries(turn: int, time: float, guests: bool) -> StringName:
	var p := part(turn, time)
	if turn:
		return &"bath_towels" if p >= FOLDED and p < GIVEN and guests else &""
	return &"bath_pail" if p >= DRAWN and p < POURED else &""


## How much steam there is over the stones (0..1): it hisses while water is poured and drifts away.
static func hiss(time: float) -> float:
	var p := part(0, time)
	return smoothstep(POURED - POURS, POURED - POURS + 0.03, p) * (1.0 - smoothstep(POURED + 0.02, POURED + 0.16, p))


# --- guests -------------------------------------------------------------------------------------------------

## Where a guest is once there: x, height of the feet as they would stand (or of the seat), z and direction. gone: the
## part of the visit that is over.
static func seat(place_: int, gone: float) -> Vector4:
	match place_:
		0, 1, 2:
			return Vector4(BathModels.TONGUE.position.x + 0.1, BathModels.FLOOR, 1.3 + [0.0, -0.68, 0.68][place_], -PI * 0.5)
		3:
			return Vector4(-5.5, IN_WATER, 3.6, PI * 0.5 + 0.1)
		4:
			return Vector4(-5.05, IN_WATER, 1.75, 0.75)
		5:
			return Vector4(-3.45, IN_WATER, 1.2, 0.1)
		BathLife.TOE:
			return Vector4(-3.95, BathModels.STEP[2].z, 5.3, PI) if gone < 0.45 else Vector4(-3.9, IN_WATER, 4.1, 2.4)
		BathLife.CHILD:
			return Vector4(-2.85, BathModels.STEP[2].z, 5.35, PI - 0.25)
	var way := 1.0 if place_ == BathLife.TUB else -1.0
	return Vector4(BathModels.HALL.x + way * TUB_AT, IN_TUB, BathModels.HALL.z, -way * PI * 0.5)


static func guest_pose(place_: int, gone: float, time: float) -> float:
	match place_:
		0, 1, 2:
			return DANGLE + fposmod(time / (3.6 + place_ * 0.5) + place_ * 0.31, 1.0) * 0.998
		BathLife.ASLEEP:
			return DOZE + fposmod(time / 6.5, 1.0) * 0.998
		BathLife.TOE:
			if gone < 0.45:
				return TOE + fposmod(time / 7.0, 1.0) * 0.998
		BathLife.CHILD:
			return KNEEL + fposmod(time / 3.1, 1.0) * 0.998
	return SOAK + fposmod(time / 8.0 + place_ * 0.23, 1.0) * 0.998


## Whoever sits: the height says where, not the feet.
static func sits(pose_now: float) -> bool:
	return pose_now >= SOAK and pose_now < LAST


static func indoors(place_: int) -> bool:
	return place_ >= BathLife.TUB


static func way(place_: int) -> PackedVector2Array:
	var to := seat(place_, 0.0)
	if place_ >= BathLife.TUB:
		return PackedVector2Array([DOOR, Vector2(5.3, 3.0), Vector2(5.3, 1.4), Vector2(3.6, 0.3), Vector2(0.0, -0.9), Vector2(-1.2, -1.6), Vector2(to.x, to.z + 0.4)])
	if place_ < BathLife.POOL:
		return PackedVector2Array([DOOR, Vector2(5.3, 3.0), Vector2(5.3, 1.6), Vector2(3.8, 0.7), Vector2(0.4, to.z), Vector2(to.x, to.z)])
	if place_ == BathLife.TOE or place_ == BathLife.CHILD:
		return PackedVector2Array([DOOR, Vector2(5.2, 6.2), Vector2(2.4, 6.1), Vector2(to.x, 6.4), Vector2(to.x, to.z)])
	return PackedVector2Array([DOOR, Vector2(5.2, 6.2), Vector2(2.4, 6.1), Vector2(-3.5, 6.4), Vector2(-3.5, 5.1), Vector2(-3.6, 4.0), Vector2(to.x, to.z)])


## Height of the feet on the way: through the water one wades.
static func height(p: Vector2) -> float:
	var from := p - BathModels.POOL
	if p.y < 5.0 and p.x < BathModels.TONGUE.position.x and from.length() < BathModels.shore(from.angle()):
		return BathModels.WATER - 0.55
	return BathModels.floor_at(p)


# --- things -------------------------------------------------------------------------------------------------

static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"bath_pail":
			BathModels.bucket(m, Vector3(0, -0.16, 0), true)
		&"bath_towels":
			BathModels.towel(m, Vector3(0, -0.08, 0), 0.17, 3)
		&"bath_towel":
			BathModels.towel(m, Vector3.ZERO, 0.15, 1)
			m.box(Vector3(-0.06, -0.01, -0.156), Vector3(0.06, 0.09, 0.156), Color("#5b83ad", 0.0))
		&"bath_steam":
			m.box(Vector3.ONE * -0.16, Vector3.ONE * 0.16, Color("#f2f7f8", 0.0))
		&"bath_drops":
			for i: int in 5:
				var at := Vector3(0.04 * (i % 2), -0.09 * i, 0.03 * (i * 3 % 4))
				m.box(at - Vector3.ONE * 0.025, at + Vector3.ONE * 0.025, Color("#a5e0de", 0.0))
		&"toy_ship":
			# in our colours, so nobody may sink it
			var blue := Color("#27457f", 0.0)
			m.box(Vector3(-0.09, -0.03, -0.2), Vector3(0.09, 0.06, 0.18), blue)
			m.box(Vector3(-0.06, -0.03, 0.18), Vector3(0.06, 0.06, 0.26), blue)
			m.box(Vector3(-0.1, 0.06, -0.21), Vector3(0.1, 0.085, 0.19), Color("#d2a03a", 0.0))
			m.box(Vector3(-0.07, 0.085, -0.2), Vector3(0.07, 0.13, -0.09), Color("#8f6232", 0.0))
			m.box(Vector3(-0.012, 0.08, 0.0), Vector3(0.012, 0.46, 0.024), WorkshopModels.LIGHT)
			m.box(Vector3(-0.13, 0.17, 0.02), Vector3(0.13, 0.38, 0.04), HouseModels.LINEN)
			m.box(Vector3(-0.045, 0.23, 0.035), Vector3(0.045, 0.32, 0.05), Color("#d2a03a", 0.0))
			m.box(Vector3(0.0, 0.42, -0.1), Vector3(0.012, 0.47, 0.01), blue)
