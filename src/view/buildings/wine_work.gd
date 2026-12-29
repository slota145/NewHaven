class_name WineWork
extends RefCounted
## What the two at the press house do by the progress of the work, and where everything lies then. Wine (the first recipe):
## one tips grapes into the tub, both tread them, an arm around the other's shoulders, then they push the bar of the press,
## and while the barrel is rolled to the wall the other one tastes, very seriously. Raisins (the second): one carries grapes
## to the trays, the other one turns them, and now and then a grape is gone. Places are in the building before turning, as
## in LeatherWork, which asks this for the press house.

## Poses of citizen.gdshader; TREAD_LEFT has the left arm around the other one.
const NIBBLE := 244
const TREAD := 246
const TREAD_LEFT := 248
const LAST := 250
## Wine: until when the grapes are fetched, tipped in, trodden and pressed.
const FETCHED := 0.07
const TIPPED := 0.15
const TRODDEN := 0.56
const PRESSED := 0.8
## Seconds of a step in the tub: both keep time.
const BEAT := 1.05
const APART := 0.56
const AT_CRATES := Vector3(-0.85, 4.0, -90)
const AT_TUB := Vector3(-2.02, 3.5, -90)
const TASTES := Vector3(1.05, 2.4, 40)
## Raisins: rounds from the crates to the trays, and what part of each is spent at the crates.
const ROUNDS := 3
const TAKING := 0.3
const AT_TRAYS := Vector3(-4.72, -0.2, -90)
const AT_TRAYS_2 := Vector3(-4.72, 1.0, -90)
const TURNING := 5.2
const TO_RACK: Array[Vector2] = [Vector2(-1.2, 2.1), Vector2(-0.2, 2.2), Vector2(0.75, 1.3), Vector2(0.95, 0.5)]
const BY_PRESS := Vector3(-1.25, 0.0, 1.95)
const ON_RACK := 8
const EACH := 2
const TRAYS_MOST := 6
const JUICE := Color("#7a1f45", 0.0)
const MUST := Color("#5f2450", 0.0)
const RAISIN: Array[Color] = [Color("#4a2338", 0.0), Color("#5b2d3f", 0.0), Color("#3a1b2d", 0.0)]


static func place(turn: int, p: float, raisins: bool) -> Vector3:
	if raisins:
		if turn:
			return AT_TRAYS_2
		return AT_CRATES if fmod(p * ROUNDS, 1.0) < TAKING else AT_TRAYS
	if turn == 0 and p < TIPPED:
		return AT_CRATES if p < FETCHED else AT_TUB
	if p < TRODDEN:
		return Vector3(WineryModels.TUB.x + (APART if turn else -APART), WineryModels.TUB.z, 0)
	if p < PRESSED:
		var press := WineryModels.PRESS
		return Vector3(press.x + 0.5, press.z - 0.95, -90) if turn else Vector3(press.x - 0.5, press.z + 0.95, 90)
	return TASTES if turn else rolling(p)


static func pose(turn: int, p: float, time: float, raisins: bool) -> float:
	if raisins:
		if turn:
			var t := fmod(time, TURNING * 3.0)
			return NIBBLE + (t / TURNING - 2.0) * 0.998 if t > TURNING * 2.0 else BreweryWork.REACH + fmod(time / 2.1, 1.0) * 0.998
		return BreweryWork.BUSY + fmod(time / 1.5, 1.0) * 0.998 if fmod(p * ROUNDS, 1.0) < TAKING else BreweryWork.REACH + fmod(time / 1.8, 1.0) * 0.998
	if turn == 0 and p < TIPPED:
		return BreweryWork.BUSY + fmod(time / 1.5, 1.0) * 0.998 if p < FETCHED else BreweryWork.TIP + 0.55
	if p < TRODDEN:
		return (TREAD_LEFT if turn else TREAD) + fmod(time / BEAT, 1.0) * 0.998
	if p < PRESSED:
		return BreweryWork.HEAVE + fmod(time / BreweryWork.HEAVE_SECONDS, 1.0) * 0.998
	if turn:
		return BreweryWork.TASTE + fmod(time / 5.2, 1.0) * 0.998
	return BreweryWork.ROLL + fposmod(rolled(p) / BreweryWork.STEP, 1.0) * 0.998


## In the arms on the way from one place to the next.
static func carries(turn: int, p: float, recipe: int) -> StringName:
	if turn:
		return &""
	if recipe:
		return &"grapes" if fmod(p * ROUNDS, 1.0) >= TAKING else &""
	return &"grapes" if p >= FETCHED and p < TIPPED else &""


## Metres the barrel has been rolled, and who rolls it.
static func rolled(p: float) -> float:
	return BreweryWork._length(TO_RACK) * smoothstep(0.0, 1.0, clampf((p - PRESSED) / (0.97 - PRESSED), 0.0, 1.0))


static func rolling(p: float) -> Vector3:
	var left := rolled(p)
	var i := 0
	while i < TO_RACK.size() - 2 and left > TO_RACK[i].distance_to(TO_RACK[i + 1]):
		left -= TO_RACK[i].distance_to(TO_RACK[i + 1])
		i += 1
	var ahead := (TO_RACK[i + 1] - TO_RACK[i]).normalized()
	var at := TO_RACK[i] + ahead * minf(left, TO_RACK[i].distance_to(TO_RACK[i + 1]))
	return Vector3(at.x, at.y, rad_to_deg(atan2(ahead.x, ahead.y)))


static func on_rack(k: int) -> Vector3:
	@warning_ignore("integer_division")
	return WineryModels.RACK + Vector3(0, (k / 4) * WineryModels.RACK_UP, (k % 4) * WineryModels.RACK_STEP)


## Where the k-th tray lies, from the lowest board up.
static func tray(k: int) -> Vector3:
	var r := WineryModels.TRAYS
	@warning_ignore("integer_division")
	return Vector3(r.get_center().x, WineryModels.BOARDS[k / 2], r.position.y + r.size.y * (0.26 + 0.48 * (k % 2)))


static func things(b: Building, p: float, walking: bool, time: float) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var works := b.cycle_active
	var raisins := works and b.second
	var wine := works and not b.second
	for k: int in mini(ceili(b.output.get(&"wine", 0) / float(EACH)), ON_RACK):
		out.append([&"cask_wine", Transform3D(Basis(Vector3.RIGHT, 0.06 * (k * 7 % 5 - 2)), on_rack(k))])
	# trays: dry ones wait to be fetched, the last ones are being laid out
	var dry := mini(ceili(b.output.get(&"raisins", 0) / 4.0), TRAYS_MOST)
	for k: int in dry:
		out.append([&"raisin_tray", Transform3D(Basis.IDENTITY, tray(k))])
	if raisins:
		var fresh := floori(p * ROUNDS + 1.0 - TAKING - (0.12 if walking else 0.0))
		for k: int in mini(fresh, TRAYS_MOST - dry):
			out.append([&"grape_tray", Transform3D(Basis.IDENTITY, tray(dry + k))])
	for i: int in mini(ceili(b.input.get(&"grapes", 0) / 4.0), 6):
		@warning_ignore("integer_division")
		out.append([&"grapes", Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.08 * (i % 3 - 1)), Vector3(-1.45, y + 0.12 + (i / 3) * 0.3, 3.6 + (i % 3) * 0.62))])
	# the tub
	var tub := WineryModels.TUB
	if wine:
		var filled := smoothstep(FETCHED, TIPPED, p) if not walking or p > TIPPED else 0.0
		var drained := smoothstep(TRODDEN, TRODDEN + 0.05, p)
		var trodden := smoothstep(TIPPED, TRODDEN, p)
		var high := 0.1 + 0.16 * filled * (1.0 - 0.35 * trodden) - 0.16 * drained
		out.append([&"tub_grapes" if trodden < 0.45 and filled > 0.1 else &"tub_must", Transform3D(Basis(Vector3.UP, 0.4 * floorf(time / BEAT * 0.5)) * Basis.from_scale(Vector3(1, maxf(high, 0.02), 1)), Vector3(tub.x, WineryModels.TUB_FLOOR - 0.03, tub.z))])
		if p >= FETCHED and p < TIPPED and not walking:
			for i: int in 6:
				var t := fposmod(time * 1.5 + i / 6.0, 1.0)
				out.append([&"grape", Transform3D(Basis(Vector3.UP, i + t * 4.0).scaled(Vector3.ONE * 1.6), Vector3(lerpf(-2.55, -2.95, t), 1.25 - 0.6 * t * t, tub.z + 0.12 * sin(i * 2.0)))])
		if p < TRODDEN and not walking:
			# it splashes when a foot comes down
			for i: int in 8:
				var t := fposmod(time / BEAT * 2.0 + i * 0.03, 1.0)
				var a := i * 2.4 + floorf(time / BEAT * 2.0)
				var side := -APART if i % 2 else APART
				out.append([&"must_drop", Transform3D(Basis.IDENTITY, Vector3(tub.x + side + cos(a) * 0.35 * t, WineryModels.TUB_FLOOR + 0.2 + 0.9 * t * (1.0 - t), tub.z + sin(a) * 0.35 * t))])
	else:
		out.append([&"tub_must", Transform3D(Basis.from_scale(Vector3(1, 0.06, 1)), Vector3(tub.x, WineryModels.TUB_FLOOR - 0.03, tub.z))])
	# the press
	var down := 0.0
	var swing := 0.25
	var press := WineryModels.PRESS
	if wine and p >= TRODDEN and p < 0.98:
		var u := clampf((p - TRODDEN) / (PRESSED - TRODDEN), 0.0, 1.0)
		down = 0.0 if walking and p < PRESSED else 0.25 * smoothstep(0.0, 0.12, u) + 0.75 * u
		swing = 0.21 * sin(time / BreweryWork.HEAVE_SECONDS * TAU) if p < PRESSED else 0.25
		out.append([&"press_must", Transform3D(Basis.from_scale(Vector3(1, 1.0 - 0.66 * down, 1)), press + Vector3(0, BreweryModels.PRESS_FLOOR, 0))])
		if down > 0.0 and p < PRESSED + 0.05:
			for i: int in 5:
				var t := fposmod(time * 1.5 + i * 0.2, 1.0)
				out.append([&"must_drop", Transform3D(Basis.from_scale(Vector3.ONE * 0.7), press + Vector3(0.04 * sin(i * 2.4), BreweryModels.PRESS_FLOOR - 0.04 - 0.12 * t * t, 0.66 + 0.12 * t))])
	out.append([&"cider_press", Transform3D(Basis(Vector3.UP, swing), press + Vector3(0, lerpf(0.86, 0.52, down), 0))])
	if wine and p >= TRODDEN:
		if p < PRESSED or walking and p < PRESSED + 0.04:
			out.append([&"cask_wine", Transform3D(Basis(Vector3.UP, 0.3), BY_PRESS + Vector3(0, y + BreweryWork.CASK_R, 0))])
		else:
			var t := BreweryWork.before(rolling(p), rolled(p))
			t.origin.y += y
			out.append([&"cask_wine", t])
	return out


# --- the things ---------------------------------------------------------------------------------------------

## A bunch of grapes painted on something flat: u along it, n out of it.
static func mark(m: MeshBuilder, at: Vector3, u: Vector3, n: Vector3, size: float) -> void:
	for part: Array in [[-0.08, 0.08, 0.0, 0.05, VineModels.GRAPE[1]], [-0.055, 0.055, -0.045, 0.005, VineModels.GRAPE[0]], [-0.028, 0.028, -0.09, -0.04, VineModels.GRAPE[1]],
			[-0.012, 0.012, 0.05, 0.1, WorkshopModels.WOOD], [0.012, 0.075, 0.06, 0.1, VineModels.LEAF[0]]]:
		var a := at + (u * float(part[0]) + Vector3.UP * float(part[2])) * size
		var b := at + (u * float(part[1]) + Vector3.UP * float(part[3])) * size + n * 0.012
		m.box(a.min(b), a.max(b), part[4], true)


## A dark barrel lying across, a bunch of grapes on both ends.
static func _cask(m: MeshBuilder, r: float, half: float) -> void:
	var one := MeshBuilder.new()
	var wood := Color("#8a5636", 0.0)
	for ring: Array in [[-1.0, -0.62, 0.87, wood], [-0.62, 0.62, 1.0, WorkshopModels._tint(wood, 1.08)], [0.62, 1.0, 0.87, wood], [-0.86, -0.72, 0.93, WorkshopModels.IRON], [0.72, 0.86, 0.93, WorkshopModels.IRON]]:
		BreweryModels._ring(one, Vector3.ZERO, float(ring[0]) * half, float(ring[1]) * half, r * float(ring[2]), ring[3])
	m.append(one, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO))
	for way: float in [-1.0, 1.0]:
		var x := way * (half + 0.002)
		m.box(Vector3(minf(x, x - way * 0.02), -r * 0.62, -r * 0.62), Vector3(maxf(x, x - way * 0.02), r * 0.62, r * 0.62), WorkshopModels.PALE, true)
		mark(m, Vector3(x, 0, 0), Vector3(0, 0, -way), Vector3(way, 0, 0), r * 4.8)
	m.box(Vector3(-0.03, r, -0.03), Vector3(0.03, r + 0.035, 0.03), WorkshopModels.WOOD)


## A flat tray, `what` lies on it.
static func _tray(m: MeshBuilder, half: Vector2, colours: Array[Color], n: int, size: float) -> void:
	m.box(Vector3(-half.x, 0, -half.y), Vector3(half.x, 0.03, half.y), WorkshopModels.LIGHT)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(-half.x, 0, s * half.y - 0.02), Vector3(half.x, 0.085, s * half.y + 0.02), WorkshopModels.WOOD)
		m.box(Vector3(s * half.x - 0.02, 0, -half.y), Vector3(s * half.x + 0.02, 0.085, half.y), WorkshopModels.WOOD)
	for i: int in n:
		var at := Vector3((OrchardModels._dice(Vector3i(i, 1, 0), 3) - 0.5) * (half.x * 2.0 - 0.12), 0.03, (OrchardModels._dice(Vector3i(i, 2, 0), 5) - 0.5) * (half.y * 2.0 - 0.12))
		m.box(at - Vector3(size, 0, size * 0.7), at + Vector3(size, size * 1.3, size * 0.7), colours[i % 3])


## What is drawn by CitizenMeshes.load_of.
static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"wine":
			_cask(m, 0.19, 0.27)
		&"cask_wine":
			_cask(m, BreweryWork.CASK_R, 0.33)
		&"wine_big":
			# a barrel, and a jug of what is in it
			var one := MeshBuilder.new()
			_cask(one, 0.3, 0.36)
			m.append(one, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-0.08, 0.34, 0)))
			for x: float in [-0.2, 0.04]:
				m.box(Vector3(x - 0.05, -0.02, -0.28), Vector3(x + 0.05, 0.12, 0.28), Color("#7a5232"))
			PotteryWork.jug(m, Vector3(0.42, 0.0, 0.42), 1.25, PotteryModels.FIRED)
		&"raisins":
			WorkshopModels._sack(m, Vector3(0, -0.17, 0), 0.2, 0.34)
			for i: int in 9:
				var a := i * 2.4
				var p := Vector3(0.1 * sqrt(i / 9.0) * cos(a), 0.19, 0.1 * sqrt(i / 9.0) * sin(a))
				m.box(p - Vector3(0.028, 0.02, 0.022), p + Vector3(0.028, 0.02, 0.022), RAISIN[i % 3])
		&"raisin_tray":
			_tray(m, Vector2(0.38, 0.5), RAISIN, 46, 0.03)
		&"raisins_big":
			_tray(m, Vector2(0.62, 0.5), RAISIN, 60, 0.05)
		&"grape_tray":
			_tray(m, Vector2(0.38, 0.5), VineModels.GRAPE, 34, 0.045)
		&"tub_grapes", &"tub_must":
			# one high, so that the scale says how much there is
			var r := WineryModels.TUB_R - 0.1
			CoopWork._round(m, Vector3.ZERO, r, 1.0, MUST if what == &"tub_grapes" else JUICE)
			for i: int in 46 if what == &"tub_grapes" else 16:
				var a := i * 2.399
				var at := Vector3(cos(a), 0, sin(a)) * (r - 0.12) * sqrt((i + 0.5) / (46.0 if what == &"tub_grapes" else 16.0))
				var s := 0.065 if what == &"tub_grapes" else 0.045
				m.box(at + Vector3(-s, 0.9, -s), at + Vector3(s, 1.0 + (0.22 if what == &"tub_grapes" else 0.08) + 0.06 * (i % 3), s), VineModels.GRAPE[i % 3])
		&"press_must":
			m.box(Vector3(-0.33, 0.02, -0.18), Vector3(0.33, 0.5, 0.18), MUST)
			m.box(Vector3(-0.18, 0.02, -0.33), Vector3(0.18, 0.501, 0.33), MUST)
		&"must_drop":
			m.box(Vector3(-0.025, -0.035, -0.025), Vector3(0.025, 0.035, 0.025), JUICE, true)
