class_name GranaryWork
extends RefCounted
## What goes on at a granary: the keepers change their work every now and then (sacks up to the loft, turning the grain,
## pouring it into the bins, and the most important one: the cat), the stock lies where it can be counted, and two cats
## live here. Places are in the building before turning (the door side is +z), as in LeatherWork.

const CAT_SACK := Vector3(4.35, 0.75, 0.42)
const SHELF_LOW := 0.55
const SHELF_STEP := 0.66
const TABLE := 0.95
const POLE := 2.35
const POLES: Array[float] = [-3.35, -2.6]
## Ticks before a keeper does something else.
const SLOT := 50
enum Job { HOIST, TURN, PET, POUR, COUNT }
const AT: Array[Vector3] = [Vector3(1.8, 0.66, 90), Vector3(-0.62, 3.12, 180), Vector3(3.68, 0.42, 90), Vector3(0.25, -2.7, 180), Vector3(0.75, 0.86, 180)]
## Poses of citizen.gdshader.
const SHOVEL := 146
const PULL := 148
const PET := 150
const TIP := 152
const SHOULDER := 154
const LAST := 156
## Seconds: a sack on its way up, swung in, the rope down again; one pull, one shovel, a sack poured out.
const UP := 7.0
const IN := 8.4
const DOWN := 10.6
const HOIST := 11.6
const PULLED := 1.4
const TURNED := 2.4
const POURED := 5.0
const SACK_LOW := 0.95
const SACK_HIGH := 3.62
## Where the sack is while it is poured: on the shoulder, and tipped over the bin (from the keeper's feet).
const ON_SHOULDER := Vector3(0.2, 1.46, -0.02)
const OVER_BIN := Vector3(0.0, 1.12, 0.52)
## How much there must be until the boxes in the yard, the bins and the tower are full.
const BOX_HOLDS := 25
const BIN_HOLDS := 70
const TOWER_HOLDS := 900
const FLOUR_SACK := 10
const CRATE := 12
const FORAGED: Array[StringName] = [&"berries", &"mushrooms", &"herbs", &"nuts", &"apples"]


## What the keeper of this turn (0 = the first of those at work) does now. Without grain there is still the cat.
static func job(b: Building, turn: int, tick: int, grain: int) -> Job:
	@warning_ignore("integer_division")
	var now := (tick / SLOT + turn + b.id) % 4 as Job
	if grain <= 0 and now != Job.PET:
		return Job.COUNT
	return now


## Where the keeper of this turn stands. With no grain several of them count at once, each their own corner.
static func place(what: Job, turn: int) -> Vector3:
	return AT[what] - (Vector3(0.95 * turn, 0, 0) if what == Job.COUNT else Vector3.ZERO)


static func in_open(what: Job) -> bool:
	return what != Job.POUR


static func pose(what: Job, time: float) -> float:
	match what:
		Job.HOIST:
			var t := fmod(time, HOIST)
			if t < UP:
				return PULL + fmod(t / PULLED, 1.0) * 0.998
			# lets the rope run through the hands
			return PULL + (0.0 if t < IN or t > DOWN else fmod((DOWN - t) / PULLED, 1.0) * 0.998)
		Job.TURN:
			return SHOVEL + fmod(time / TURNED, 1.0) * 0.998
		Job.PET:
			return PET + fmod(time / 3.4, 1.0) * 0.998
		Job.POUR:
			return TIP + fmod(time / POURED, 1.0) * 0.998
	return 84.0 + fmod(time / 6.0, 1.0) * 0.998


## How high the sack on the rope hangs (its neck), and how far it is inside the hatch; below 0 = only the hook is there.
static func sack(time: float) -> Vector2:
	var t := fmod(time, HOIST)
	if t < UP:
		var pull := floorf(t / PULLED)
		var part := smoothstep(0.25, 0.85, fmod(t / PULLED, 1.0))
		return Vector2(lerpf(SACK_LOW, SACK_HIGH, (pull + part) / (UP / PULLED)), 0.0)
	if t < IN:
		return Vector2(SACK_HIGH, smoothstep(UP, IN - 0.3, t))
	return Vector2(lerpf(SACK_HIGH, SACK_LOW, smoothstep(IN, DOWN, t)), -1.0)


## The sack that goes up, its rope, and what flies about while somebody works: [name of CitizenMeshes.load_of, place].
static func with_keeper(what: Job, time: float, grain: int) -> Array[Array]:
	var out: Array[Array] = []
	var floor_y := BuildingModels.FLOOR_Y
	match what:
		Job.HOIST:
			var s := sack(time)
			var top := Vector3(GranaryModels.DOOR, GranaryModels.BEAM_Y - 0.2, GranaryModels.ROPE_Z)
			var neck := Vector3(top.x, s.x, top.z - maxf(s.y, 0.0) * 0.85)
			var sway := 0.05 * sin(time * 2.3)
			if s.y >= 0.0 and s.y < 0.98:
				out.append([&"hung_sack", Transform3D(Basis(Vector3.BACK, sway), neck)])
			out.append([&"rope", between(top, neck)])
			if s.y < 0.0:
				out.append([&"hook", Transform3D(Basis.IDENTITY, neck)])
			var t := pose(what, time) - PULL
			var hands := (PersonPose.hand(0, PersonPose.pull(t)) + PersonPose.hand(1, PersonPose.pull(t))) * 0.5
			out.append([&"rope", between(top + Vector3(-0.08, 0, 0), _spot(what) * hands)])
		Job.TURN:
			var t := fmod(time / TURNED, 1.0)
			var fly := (t - 0.52) / 0.3
			if fly > 0.0 and fly < 1.0:
				for i: int in 14:
					var h := hash(i * 7 + floori(time / TURNED))
					var k := clampf(fly * 1.25 - (h & 15) / 60.0, 0.0, 1.0)
					var at := Vector3(-0.6 - 0.3 * k + ((h >> 4) & 15) / 80.0, floor_y + 0.62 + 0.5 * k - 0.62 * k * k, 2.02 + ((h >> 8) & 15) / 60.0)
					if k > 0.0 and k < 1.0:
						out.append([&"grain", Transform3D(Basis.IDENTITY, at)])
		Job.POUR:
			var t := fmod(time / POURED, 1.0)
			var tip := smoothstep(0.24, 0.42, t)
			var spot := _spot(what)
			if t < 0.86:
				out.append([&"grain_sack", spot * Transform3D(Basis(Vector3.BACK, 1.45 * (1.0 - tip)) * Basis(Vector3.RIGHT, 2.05 * tip), ON_SHOULDER.lerp(OVER_BIN, tip))])
			if t > 0.4 and t < 0.84 and grain > 0:
				for i: int in 16:
					var k := fposmod(time * 2.6 + i / 16.0, 1.0)
					var h := hash(i)
					out.append([&"grain", spot * Transform3D(Basis.IDENTITY, Vector3(((h & 15) / 15.0 - 0.5) * 0.18, 1.0 - 0.1 * k - 0.42 * k * k, 0.8 + 0.2 * k + ((h >> 4) & 15) / 200.0))])
	return out


## The rope while nobody works at it: tied up beside the door, the hook out of the way of heads.
static func resting_rope() -> Array[Array]:
	var top := Vector3(GranaryModels.DOOR, GranaryModels.BEAM_Y - 0.2, GranaryModels.ROPE_Z)
	var hook := Vector3(top.x, 2.6, top.z)
	return [[&"rope", between(top, hook)], [&"hook", Transform3D(Basis.IDENTITY, hook)]]


## Where somebody at this work stands, as a place in the building.
static func _spot(what: Job) -> Transform3D:
	var p := AT[what]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, BuildingModels.FLOOR_Y + 0.02, p.y))


static func between(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var up := Vector3.UP if absf(way.normalized().y) < 0.95 else Vector3.RIGHT
	return Transform3D(Basis.looking_at(-way.normalized(), up) * Basis.from_scale(Vector3(1, 1, way.length())), a)


# --- the stock ---------------------------------------------------------------------------------------------

## How full something is that begins to fill when there are `from` and holds `size`.
static func level(n: int, from: int, size: int) -> float:
	return clampf(float(n - from) / size, 0.0, 1.0)


## Grain in the two boxes of the yard, to be seen by everybody.
static func in_yard(grain: int) -> Array[Array]:
	var out: Array[Array] = []
	for i: int in 2:
		var full := level(grain, i * BOX_HOLDS, BOX_HOLDS)
		if full > 0.0:
			out.append([&"grain_box", Transform3D(Basis.from_scale(Vector3(1.0, 0.12 + 0.88 * full, 1.0)), GranaryModels.BOXES[i])])
	return out


## Everything inside, for a granary one looks into. stock: what of each good belongs to this granary.
static func inside(stock: Dictionary[StringName, int]) -> Array[Array]:
	var out: Array[Array] = []
	var y := BuildingModels.FLOOR_Y
	var grain: int = stock.get(&"grain", 0)
	for i: int in 4:
		var full := level(grain, 2 * BOX_HOLDS + i * BIN_HOLDS, BIN_HOLDS)
		if full > 0.0:
			out.append([&"grain_bin", Transform3D(Basis.from_scale(Vector3(1.0, 0.08 + 0.92 * full, 1.0)), GranaryModels.BINS[3 - i])])
	var tower := level(grain, 2 * BOX_HOLDS + 4 * BIN_HOLDS, TOWER_HOLDS)
	if tower > 0.0:
		out.append([&"grain_tower", Transform3D(Basis.from_scale(Vector3(1.0, 0.3 + 5.0 * tower, 1.0)), GranaryModels.TOWER + Vector3(0, y, 0))])
	# flour: first on the loft, then on the floor at the back
	for i: int in mini(ceili(stock.get(&"flour", 0) / float(FLOUR_SACK)), 21):
		var at := Vector3(1.6 + (i % 5) * 0.56, GranaryModels.LOFT, -2.15)
		if i >= 5:
			@warning_ignore("integer_division")
			var row := (i - 5) / 5
			at = Vector3(1.75 + (i % 5) * 0.56, y + (0.5 if row >= 2 else 0.0), -4.2 + 0.46 * (row % 2))
		out.append([&"flour_sack", Transform3D(Basis(Vector3.UP, 0.2 * (i * 7 % 5 - 2)), at)])
	# every vegetable has its place on the shelves
	for k: int in Crops.KINDS.size():
		var kind := Crops.KINDS[k]
		@warning_ignore("integer_division")
		var high := SHELF_LOW + (k / 2) * SHELF_STEP + 0.12
		for i: int in mini(ceili(stock.get(kind, 0) / float(CRATE)), 4):
			out.append([kind, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(GranaryModels.SHELF_X, high, 0.36 + (k % 2) * 2.24 + i * 0.55))])
	_hang(out, &"onion_braid", stock.get(&"onions", 0), 8, 6, POLES[0], 0.4, 0.5)
	_hang(out, &"hung_fish", stock.get(&"fish", 0), 5, 12, POLES[1], 0.3, 0.17)
	_hang(out, &"ham", stock.get(&"meat", 0), 5, 8, POLES[1], 2.6, 0.24)
	for i: int in FORAGED.size():
		if stock.get(FORAGED[i], 0) > 0:
			var at := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.72, TABLE + 0.14, 1.75 + i * 0.44))
			out.append([&"basket", at])
			out.append([StringName("heap_" + FORAGED[i]), at])
	# crates under the table
	for k: int in 2:
		# two of these that there are
		var kept := _kept(stock, k)
		for i: int in mini(ceili(stock.get(kept, 0) / float(CRATE)), 2):
			out.append([kept, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.72, BuildingModels.FLOOR_Y + 0.17, 1.95 + (k * 2 + i) * 0.7))])
	for i: int in mini(ceili(stock.get(&"bread", 0) / 4.0), 12):
		@warning_ignore("integer_division")
		out.append([&"loaf", Transform3D(Basis(Vector3.UP, 0.15 * (i % 3 - 1)), Vector3(-1.86 + (i % 2) * 0.24, TABLE + 0.1 * (i / 6), 3.9 + (i / 2 % 3) * 0.17))])
	return out


static func _hang(out: Array[Array], what: StringName, n: int, each: int, most: int, x: float, z: float, step: float) -> void:
	for i: int in mini(ceili(float(n) / each), most):
		out.append([what, Transform3D(Basis(Vector3.UP, 0.3 * (i % 3 - 1)), Vector3(x, POLE - 0.16, z + i * step))])


## What stands under the table: the first two of these goods that there are.
static func _kept(stock: Dictionary[StringName, int], k: int) -> StringName:
	var there: Array[StringName] = []
	for good: StringName in [&"cheese", &"milk", &"eggs", &"raisins", &"grapes", &"olives", &"gingerbread", &"pancakes", &"salted_fish", &"sauerkraut"]:
		if stock.get(good, 0) > 0:
			there.append(good)
	return there[k] if k < there.size() else &""


# --- cats --------------------------------------------------------------------------------------------------

## Places of the yard cat: where, how it looks (degrees), and whether it sleeps there.
const YARD: Array[Array] = [[CAT_SACK, -60.0, true], [Vector3(3.15, 0.27, 0.6), 20.0, false], [CAT_SACK, 15.0, false], [Vector3(1.9, 0.45, -0.02), 0.0, false], [CAT_SACK, 80.0, true], [Vector3(-0.62, 0.79, 1.42), 60.0, false]]
## The other one lives on the ridge of the lower roof, and inside when the roof is off or in winter.
const RIDGE: Array[Array] = [[Vector3(-2.95, 4.5, 3.7), 90.0, true], [Vector3(-2.95, 4.5, 1.6), 150.0, false], [Vector3(-2.95, 4.5, 3.9), 10.0, false], [Vector3(-2.95, 4.5, 2.6), -80.0, true]]
const INDOORS: Array[Array] = [[Vector3(3.9, 2.73, -1.0), 200.0, true], [Vector3(-1.75, 1.0, 1.2), 100.0, false]]
const STAY := 130
const CAT_PACE := 1.1


## The two cats: [name, place]. petted: somebody strokes the first one, so it stays on its sack.
static func cats(b: Building, time: float, seconds: float, petted: bool, open: bool, winter: bool) -> Array[Array]:
	var out: Array[Array] = []
	var first := (b.id * 3) % 3
	if petted:
		out.append(resting(CAT_SACK, -90.0, floori(time / 75.0) % 2 == 1, first, seconds))
	else:
		out.append(_going(YARD, time + b.id * 37.0, first, seconds))
	if open or winter:
		var at := INDOORS[floori(time / 400.0) % 2]
		if open:
			out.append(resting(at[0], at[1], at[2], (first + 1) % 3, seconds))
	else:
		out.append(_going(RIDGE, time + b.id * 53.0, (first + 1) % 3, seconds))
	return out


## A mouse that runs along the wall now and then. The cats have seen it.
static func mouse(b: Building, time: float) -> Array[Array]:
	var t := fposmod(time + b.id * 61.0, 230.0) / 7.0
	if t > 1.0:
		return []
	var stop := 0.12 * sin(t * TAU * 2.0)
	return [[&"mouse", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(lerpf(1.5, 4.1, clampf(t + stop * t * (1.0 - t), 0.0, 1.0)), 0.27, 0.86))]]


static func _going(places: Array[Array], time: float, coat: int, seconds: float) -> Array:
	var n := floori(time / STAY)
	var here := places[n % places.size()]
	var next := places[(n + 1) % places.size()]
	var from: Vector3 = here[0]
	var to: Vector3 = next[0]
	var takes := maxf(from.distance_to(to) / CAT_PACE, 0.01)
	var left := STAY - fposmod(time, STAY)
	if left >= takes or from == to:
		return resting(from, here[1], here[2], coat, seconds)
	# jumps down at the start and up at the end, walks between
	var t := 1.0 - left / takes
	var at := from.lerp(to, t)
	var ground := minf(from.y, to.y)
	at.y = maxf(ground, maxf(lerpf(from.y, ground, smoothstep(0.0, 0.22, t)), lerpf(to.y, ground, smoothstep(1.0, 0.78, t))))
	if from.y != to.y:
		at.y += 0.12 * maxf(sin(clampf(t / 0.22, 0.0, 1.0) * PI) * float(from.y > ground), sin(clampf((1.0 - t) / 0.22, 0.0, 1.0) * PI) * float(to.y > ground))
	var way := to - from
	var step := &"cat_walk_a_" if fmod(t * takes * 2.6, 1.0) < 0.5 else &"cat_walk_b_"
	return [StringName(String(step) + str(coat)), Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), at)]


## A cat that stays where it is: [name, place].
static func resting(at: Vector3, look: float, sleeps: bool, coat: int, seconds: float) -> Array:
	var turn := Basis(Vector3.UP, deg_to_rad(look))
	if sleeps:
		var breath := 1.0 + 0.045 * sin(seconds * 1.7)
		return [StringName("cat_sleep_%d" % coat), Transform3D(turn * Basis.from_scale(Vector3(1.0, breath, 1.0)), at)]
	return [StringName(("cat_sit_%d" if fmod(seconds, 2.8) < 1.5 else "cat_sit_b_%d") % coat), Transform3D(turn, at)]
